// luawork2d · native window, rendering, and input for macOS
#import <Cocoa/Cocoa.h>
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"

static int W = 960, H = 540, requestedWidth = 960, requestedHeight = 540;
static NSWindow *gameWindow;
static CGContextRef canvas;
static lua_State *game;
static NSString *entry, *failure;
static NSMutableDictionary *images, *fonts;
static NSMutableSet<NSString *> *down, *pressed;
static CGPoint mouse;
static double elapsed, deadline;
static BOOL reload;

static double now(void) { return NSProcessInfo.processInfo.systemUptime; }

static NSString *str(lua_State *L, int i) {
    const char *s = luaL_checkstring(L, i);
    NSString *value = [NSString stringWithUTF8String:s];
    if (!value) luaL_argerror(L, i, "expected UTF-8");
    return value;
}
static CGFloat num(lua_State *L, int i) {
    double n = luaL_checknumber(L, i);
    if (!isfinite(n)) luaL_argerror(L, i, "expected a finite number");
    return n;
}
static unsigned color(lua_State *L, int i) {
    const char *s = luaL_optstring(L, i, "ffffff");
    if (*s == '#') s++;
    size_t n = strlen(s);
    if ((n != 6 && n != 8) || strspn(s, "abcdefABCDEF0123456789") != n)
        luaL_argerror(L, i, "expected a color in #RRGGBB or #RRGGBBAA format");
    unsigned rgba = (unsigned)strtoul(s, NULL, 16);
    return n == 6 ? (rgba << 8) | 255 : rgba;
}
static void ink(unsigned rgba) {
    CGFloat r = (rgba >> 24) / 255.0, g = (rgba >> 16 & 255) / 255.0;
    CGFloat b = (rgba >> 8 & 255) / 255.0, a = (rgba & 255) / 255.0;
    CGContextSetRGBFillColor(canvas, r, g, b, a);
    CGContextSetRGBStrokeColor(canvas, r, g, b, a);
}
static int box(lua_State *L) {
    CGRect rect = CGRectMake(num(L,1), num(L,2), num(L,3), num(L,4));
    CGFloat r = luaL_optnumber(L,6,0);
    ink(color(L,5));
    r = fmin(r, fmin(rect.size.width, rect.size.height) / 2);
    if (r > 0) {
        CGPathRef path = CGPathCreateWithRoundedRect(rect,r,r,NULL);
        CGContextAddPath(canvas,path);
        CGContextFillPath(canvas);
        CGPathRelease(path);
    } else CGContextFillRect(canvas,rect);
    return 0;
}
static int circle(lua_State *L) {
    CGFloat x = num(L,1), y = num(L,2), r = num(L,3);
    ink(color(L,4));
    CGContextFillEllipseInRect(canvas,CGRectMake(x-r,y-r,2*r,2*r));
    return 0;
}
static int line(lua_State *L) {
    CGFloat x1=num(L,1), y1=num(L,2), x2=num(L,3), y2=num(L,4);
    CGFloat width = luaL_optnumber(L,6,1);
    ink(color(L,5));
    CGContextSetLineWidth(canvas,width);
    CGContextMoveToPoint(canvas,x1,y1);
    CGContextAddLineToPoint(canvas,x2,y2);
    CGContextStrokePath(canvas);
    return 0;
}
static void writeText(NSString *text, CGFloat x, CGFloat y, CGFloat size, unsigned rgba,
                      NSString *align) {
    NSNumber *key = @(size);
    if (!fonts[key]) {
        fonts[key] = CFBridgingRelease(CTFontCreateWithName(CFSTR("AvenirNext-Bold"),size,NULL));
    }
    NSDictionary *attrs = @{(__bridge id)kCTFontAttributeName: fonts[key],
                            (__bridge id)kCTForegroundColorFromContextAttributeName: @YES};
    ink(rgba);
    for (NSString *row in [text componentsSeparatedByString:@"\n"]) {
        NSAttributedString *s = [[NSAttributedString alloc] initWithString:row attributes:attrs];
        CTLineRef t = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)s);
        CGFloat width = CTLineGetTypographicBounds(t,NULL,NULL,NULL);
        CGFloat dx = [align isEqualToString:@"center"] ? width / 2 :
                     [align isEqualToString:@"right"] ? width : 0;
        CGContextSetTextMatrix(canvas,CGAffineTransformMakeScale(1,-1));
        CGContextSetTextPosition(canvas,round(x-dx),round(y+size));
        CTLineDraw(t,canvas);
        CFRelease(t);
        y += size*1.35;
    }
}
static int text(lua_State *L) {
    CGFloat size = luaL_optnumber(L,4,20);
    luaL_argcheck(L, size > 0 && size <= 1000, 4, "expected a font size from 1 to 1000");
    writeText(str(L,1),num(L,2),num(L,3),size,color(L,5),
              lua_isnoneornil(L,6) ? @"left" : str(L,6));
    return 0;
}
static CGImageRef picture(lua_State *L) {
    NSString *path = str(L,1);
    if (!images[path]) {
        NSURL *url = [NSURL fileURLWithPath:path];
        CGImageSourceRef src = CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
        CGImageRef img = src ? CGImageSourceCreateImageAtIndex(src,0,NULL) : NULL;
        if (src) CFRelease(src);
        if (!img) luaL_error(L,"Could not load image: %s",path.UTF8String);
        images[path] = CFBridgingRelease(img);
    }
    return (__bridge CGImageRef)images[path];
}
static int dimensions(lua_State *L) {
    CGImageRef img = picture(L);
    lua_pushinteger(L, CGImageGetWidth(img));
    lua_pushinteger(L, CGImageGetHeight(img));
    return 2;
}
static int paint(lua_State *L) {
    CGImageRef img = picture(L);
    CGFloat x=num(L,2), y=num(L,3);
    CGFloat w=luaL_optnumber(L,4,CGImageGetWidth(img)), h=luaL_optnumber(L,5,CGImageGetHeight(img));
    CGFloat angle=luaL_optnumber(L,6,0), alpha=luaL_optnumber(L,7,1);
    CGContextSaveGState(canvas);
    CGContextTranslateCTM(canvas,x,y);
    CGContextRotateCTM(canvas,angle * M_PI/180.0);
    CGContextScaleCTM(canvas,1,-1);
    CGContextSetAlpha(canvas,alpha);
    CGContextDrawImage(canvas,CGRectMake(-w/2,-h/2,w,h),img);
    CGContextRestoreGState(canvas);
    return 0;
}
static int held(lua_State *L) { lua_pushboolean(L,[down containsObject:str(L,1)]); return 1; }
static int tapped(lua_State *L) { lua_pushboolean(L,[pressed containsObject:str(L,1)]); return 1; }
static int cursor(lua_State *L) {
    lua_pushnumber(L,mouse.x);
    lua_pushnumber(L,mouse.y);
    return 2;
}
static int clockTime(lua_State *L) { lua_pushnumber(L,elapsed); return 1; }
static int restart(lua_State *L) { reload=YES; return 0; }

static const luaL_Reg api[] = {
    {"rect",box},{"circle",circle},{"line",line},{"text",text},
    {"image",paint},{"imageSize",dimensions},{"down",held},{"pressed",tapped},
    {"mouse",cursor},{"time",clockTime},{"restart",restart},{NULL,NULL}
};

// Keep the window responsive after a Lua error.
static void timeLimit(lua_State *L, lua_Debug *ar) {
    if (now() > deadline) luaL_error(L,"Lua timed out. Check for an infinite loop.");
}
static int traceback(lua_State *L) {
    luaL_traceback(L,L,lua_tostring(L,1) ?: "Lua error",1);
    return 1;
}
static void report(void) {
    const char *error = lua_tostring(game,-1);
    failure = error ? [NSString stringWithUTF8String:error] : nil;
    if (!failure) failure = @"Unknown Lua error";
    fprintf(stderr,"%s\n", failure.UTF8String);
    lua_settop(game,0);
}
static void invoke(const char *name, double dt) {
    if (failure) return;
    lua_settop(game,0);
    lua_pushcfunction(game,traceback);
    if (name) {
        lua_getglobal(game,name);
        if (lua_isnil(game,-1)) { lua_settop(game,0); return; }
    } else if (luaL_loadfile(game,entry.fileSystemRepresentation) != LUA_OK) {
        report();
        return;
    }
    if (dt >= 0) lua_pushnumber(game,dt);
    deadline = now() + 2.0;
    if (lua_pcall(game,dt >= 0,0,1) != LUA_OK) report();
    lua_settop(game,0);
}
// Keep size properties virtual so repeated assignments also reach __newindex.
static int *dimension(lua_State *L) {
    if (lua_type(L,2) != LUA_TSTRING) return NULL;
    const char *key = lua_tostring(L,2);
    if (!strcmp(key,"width") || !strcmp(key,"witdh")) return &requestedWidth;
    if (!strcmp(key,"height")) return &requestedHeight;
    return NULL;
}
static int readSize(lua_State *L) {
    int *value = dimension(L);
    if (!value) return 0;
    lua_pushinteger(L,*value);
    return 1;
}
static int writeSize(lua_State *L) {
    int *value = dimension(L);
    if (!value) { lua_rawset(L,1); return 0; }
    lua_Integer n = luaL_checkinteger(L,3);
    if (n < 64 || n > 4096) return luaL_error(L,"Window dimensions must be 64 to 4096 pixels");
    *value = (int)n;
    return 0;
}
static BOOL resizeCanvas(int width, int height) {
    if (canvas && width==W && height==H) return YES;
    CGColorSpaceRef space=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef next=CGBitmapContextCreate(NULL,width,height,8,0,space,(CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!next) return NO;
    if (canvas) CGContextRelease(canvas);
    canvas=next;
    W=width; H=height;
    CGContextTranslateCTM(canvas,0,H);
    CGContextScaleCTM(canvas,1,-1);
    CGContextSetInterpolationQuality(canvas,kCGInterpolationNone);
    if (gameWindow) {
        NSRect screen=(gameWindow.screen ?: NSScreen.mainScreen).visibleFrame;
        NSRect available=[gameWindow contentRectForFrameRect:screen];
        double scale=fmin(1.0,fmin(available.size.width/W,available.size.height/H));
        gameWindow.contentMinSize=NSMakeSize(W*scale/4,H*scale/4);
        gameWindow.contentAspectRatio=NSMakeSize(W,H);
        [gameWindow setContentSize:NSMakeSize(W*scale,H*scale)];
        [gameWindow center];
    }
    return YES;
}
static void applySize(void) {
    if (!resizeCanvas(requestedWidth,requestedHeight)) {
        requestedWidth=W; requestedHeight=H;
        failure=@"Could not allocate the requested canvas";
    }
    NSView *view=gameWindow.contentView;
    if (view && view.bounds.size.width>0 && view.bounds.size.height>0) {
        NSPoint pos=[view convertPoint:gameWindow.mouseLocationOutsideOfEventStream fromView:nil];
        mouse=CGPointMake(pos.x*W/view.bounds.size.width,H-pos.y*H/view.bounds.size.height);
    }
}
static void startGame(void) {
    requestedWidth=960;
    requestedHeight=540;
    if (game) lua_close(game);
    images = [NSMutableDictionary dictionary];
    fonts = [NSMutableDictionary dictionary];
    down = [NSMutableSet set];
    pressed = [NSMutableSet set];
    elapsed=0;
    reload=NO;
    failure=nil;
    game=luaL_newstate();
    luaL_openlibs(game);
    lua_getglobal(game,"package");
    lua_pushliteral(game,"./?.lua;./?/init.lua");
    lua_setfield(game,-2,"path");
    lua_pop(game,1);
    luaL_newlib(game,api);
    lua_newtable(game);
    lua_pushcfunction(game,readSize); lua_setfield(game,-2,"__index");
    lua_pushcfunction(game,writeSize); lua_setfield(game,-2,"__newindex");
    lua_setmetatable(game,-2);
    lua_setglobal(game,"_runtime");
    lua_sethook(game,timeLimit,LUA_MASKCOUNT,50000);
    invoke(NULL,-1);
}
static void frame(double dt) {
    if (reload) startGame();
    applySize();
    elapsed += dt;
    invoke("update",dt);
    if (W!=requestedWidth || H!=requestedHeight) applySize();
    CGContextClearRect(canvas,CGRectMake(0,0,W,H));
    invoke("draw",-1);
    invoke("_effects",dt);
    [pressed removeAllObjects];
    if (failure) {
        ink(0x171626ff);
        CGContextFillRect(canvas,CGRectMake(0,0,W,H));
        writeText(@"Lua error",38,28,30,0xffaa86ff,nil);
        CGFloat y = 95;
        for (__strong NSString *row in [failure componentsSeparatedByString:@"\n"]) {
            while (row.length && y < H-90) {
                NSRange span = [row rangeOfComposedCharacterSequencesForRange:NSMakeRange(0,MIN(row.length,79))];
                writeText([row substringWithRange:span],40,y,17,0xf5f2ffff,nil);
                y += 25;
                row = [row substringFromIndex:NSMaxRange(span)];
            }
        }
        writeText(@"Fix the code in VS Code and press ⌘S to try again.",40,H-68,20,0x68efd5ff,nil);
    }
}
static BOOL savePNG(NSString *path) {
    CGImageDestinationRef out = CGImageDestinationCreateWithURL(
        (__bridge CFURLRef)[NSURL fileURLWithPath:path],CFSTR("public.png"),1,NULL);
    if (!out) return NO;
    CGImageRef image=CGBitmapContextCreateImage(canvas);
    CGImageDestinationAddImage(out,image,NULL);
    BOOL ok=CGImageDestinationFinalize(out);
    CGImageRelease(image);
    CFRelease(out);
    return ok;
}

// Watch Lua and image files, including atomic saves.
static NSDictionary *stamps(void) {
    NSMutableDictionary *files=[NSMutableDictionary dictionary];
    NSDirectoryEnumerator *all=[[NSFileManager defaultManager] enumeratorAtPath:@"."];
    for (NSString *name in all) {
        if ([name.lastPathComponent hasPrefix:@"."]) { [all skipDescendants]; continue; }
        if ([@[@"lua",@"png",@"jpg",@"jpeg"] containsObject:name.pathExtension.lowercaseString])
            files[name]=all.fileAttributes.fileModificationDate ?: [NSDate distantPast];
    }
    return files;
}
static NSString *button(NSEvent *e) {
    switch (e.keyCode) {
        case 123: return @"left"; case 124: return @"right";
        case 125: return @"down"; case 126: return @"up";
        case 49: return @"space"; case 36: return @"enter";
        case 48: return @"tab"; default: return e.charactersIgnoringModifiers.lowercaseString ?: @"";
    }
}
static void press(NSString *key) {
    if (![down containsObject:key]) [pressed addObject:key];
    [down addObject:key];
}

@interface PlayView : NSView <NSWindowDelegate>
@end
@implementation PlayView {
    double last, nextPoll;
    NSDictionary *previous;
}
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isOpaque { return YES; }
- (void)drawRect:(NSRect)dirty {
    CGContextRef ctx=NSGraphicsContext.currentContext.CGContext;
    CGContextSetRGBFillColor(ctx,0.07,0.08,0.16,1);
    CGContextFillRect(ctx,self.bounds);
    CGImageRef image=CGBitmapContextCreateImage(canvas);
    CGContextSetInterpolationQuality(ctx,kCGInterpolationNone);
    CGContextDrawImage(ctx,self.bounds,image);
    CGImageRelease(image);
}
- (void)tick:(NSTimer *)timer {
    double t=now();
    if (t >= nextPoll) {
        NSDictionary *current=stamps();
        if (previous && ![previous isEqualToDictionary:current]) reload=YES;
        previous=current;
        nextPoll=t+0.22;
    }
    if (self.window.isMiniaturized) { last=t; return; }
    frame(last ? fmin(t-last,0.05) : 0);
    last=t;
    self.needsDisplay=YES;
}
- (void)keyDown:(NSEvent *)e {
    if (e.keyCode==53) { [self.window performClose:nil]; return; }
    if (e.keyCode==120) { reload=YES; return; } // F2
    if (!e.isARepeat) press(button(e));
}
- (void)keyUp:(NSEvent *)e { [down removeObject:button(e)]; }
- (void)mouseDown:(NSEvent *)e { press(@"mouse1"); }
- (void)mouseUp:(NSEvent *)e { [down removeObject:@"mouse1"]; }
- (void)rightMouseDown:(NSEvent *)e { press(@"mouse2"); }
- (void)rightMouseUp:(NSEvent *)e { [down removeObject:@"mouse2"]; }
- (void)windowDidResignKey:(NSNotification *)n { [down removeAllObjects]; [pressed removeAllObjects]; }
- (void)windowWillClose:(NSNotification *)n { [NSApp terminate:nil]; }
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        BOOL check = argc > 1 && !strcmp(argv[1],"--check");
        int idx=check ? 2 : 1;
        entry = argc > idx ? @(argv[idx]) : @"main.lua";
        if (!resizeCanvas(960,540)) return 1;
        reload=YES;
        if (check) {
            frame(1.0/60);
            BOOL ok=argc<=idx+1 || savePNG(@(argv[idx+1]));
            lua_close(game);
            CGContextRelease(canvas);
            if (!ok) fprintf(stderr,"Could not save PNG.\n");
            if (!failure && ok) printf("OK  %s\n",entry.UTF8String);
            return !ok || failure != nil;
        }
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        NSMenu *bar=[NSMenu new];
        NSMenuItem *appItem=[bar addItemWithTitle:@"" action:nil keyEquivalent:@""];
        NSMenu *menu=[NSMenu new];
        [menu addItemWithTitle:@"Quit luawork2d" action:@selector(terminate:) keyEquivalent:@"q"];
        appItem.submenu=menu;
        NSApp.mainMenu=bar;
        NSWindowStyleMask style=NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|
                                NSWindowStyleMaskResizable|NSWindowStyleMaskMiniaturizable;
        NSWindow *window=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,W,H)
            styleMask:style backing:NSBackingStoreBuffered defer:NO];
        window.releasedWhenClosed=NO;
        window.contentAspectRatio=NSMakeSize(W,H);
        window.contentMinSize=NSMakeSize(W/2,H/2);
        window.title=[@"luawork2d   ·   " stringByAppendingString:entry.lastPathComponent];
        PlayView *view=[[PlayView alloc] initWithFrame:window.contentView.bounds];
        gameWindow=window;
        window.contentView=view;
        window.delegate=view;
        [window makeFirstResponder:view];
        [window center];
        [window makeKeyAndOrderFront:nil];
        [NSApp activateIgnoringOtherApps:YES];
        [NSTimer scheduledTimerWithTimeInterval:1.0/60 target:view selector:@selector(tick:)
                                      userInfo:nil repeats:YES];
        [NSApp run];
    }
    return 0;
}
