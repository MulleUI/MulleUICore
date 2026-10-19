# MulleUICore

#### Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.

This library combines MulleUIWindow (windows, views, events) with MulleGraphics
(CALayer) into a single framework. It is the main starting point for developing
MulleUI code without widgets and without the Foundation (which introduces
NSString).

With MulleUI you can

* create windows with **UIWindow**
* layout window contents with **UIView**
* handle events as a **UIEvent** in your UIView
* do drawings in your UIView with **CALayer**
* animate your UIView or CALayer with **CAAnimation**

MulleUI will utilize a platform specific drawing library variant of **nanovg**.

For exact fills and strokes, see
[MulleCG's pixel-perfect rectangles](//github.com/MulleUI/MulleCG#how-to-draw-pixel-perfect-rectangles).

> #### Note
>
> MulleUICore includes MulleCA. Both MulleCA and MulleCG pull in the CGColor
> typedef, so keep MulleGraphics before MulleUICore in your dependency list to
> preserve the required order (see MulleCG's README).





| Release Version                                       | Release Notes  | AI Documentation
|-------------------------------------------------------|----------------|---------------
| ![Mulle kybernetiK tag](https://img.shields.io/github/tag/MulleUI/MulleUICore.svg) [![Build Status](https://github.com/MulleUI/MulleUICore/workflows/CI/badge.svg)](//github.com/MulleUI/MulleUICore/actions) | [RELEASENOTES](RELEASENOTES.md) | [DeepWiki for MulleUICore](https://deepwiki.com/MulleUI/MulleUICore)




## Documentation & Guides

* [API Summary](asset/dox/api/toc)
* [Coder Guide](asset/howto/coder/mulle-ui-core)
* [Debugger Guide](asset/howto/debugger/mulle-ui-core)
* [Verifier Guide](asset/howto/verifier/mulle-ui-core)

## Usage

MulleUICore is the minimal amount of glue to put a `UIWindow`, a `UIView`
and a `CALayer` together and run the event loop:

``` objc
#import <MulleUICore/MulleUICore.h>

static BOOL   draw( CGGraphicsLayer *layer, CGContext *context)
{
   CGContextStrokeRectWithColor( context,
                                 CGRectInset( [layer canvas], 8, 8),
                                 4.0,
                                 CGColorMakeRed());
   return( NO);
}


int  main( void)
{
   UIApplication    *app;
   UIWindow         *window;
   UIView           *view;
   CGGraphicsLayer  *layer;

   app = [UIApplication sharedInstance];

   window = [UIWindow windowWithFrame:CGRectMake( 0.0, 0.0, 320.0, 320.0)
                      titleUTF8String:"Demo"
                            styleMask:UIWindowStyleMaskDefault];

   layer = [CGGraphicsLayer layerWithFrame:CGRectMake( 10.0, 10.0, 300.0, 300.0)];
   [layer setDrawCallback:draw];

   view = [UIView viewWithLayer:layer];
   [[window contentView] addSubview:view];

   [app addWindow:window];
   return( [app runApp]);
}
```

The window drives the frame loop: it creates the layers and their `CGContext`s
for you and calls each draw callback once per frame. Return `NO` from the
callback to preempt the layer's own drawing, or `YES` to draw underneath it
(see [MulleGraphics](//github.com/MulleUI/MulleGraphics)).

## Build the demo

The `demo/` folder is a [mulle-sde](//github.com/mulle-sde) project:

``` sh
cd demo
mulle-sde craft
```

At the lowest level, MulleUI relies on an external library like GLFW or SDL2 to
interface with the operating system and provide a graphics context. This
context could be OpenGL, Vulkan, Metal, or DirectX depending on platform support.

GLFW and SDL2 take care of creating a window, handling input events, and making
the GPU accessible via a graphics API. They provide cross-platform abstractions
over the OS-specific implementations.

On top of the graphics context, MulleUI uses the nanovg library to provide 2D
vector graphics rendering. Nanovg offers functions like shapes, text, images
etc that it renders using the underlying OpenGL/Vulkan context provided by
GLFW/SDL2.

Nanovg serves as a hardware-accelerated scene graph and renderer optimized for
UI elements. It takes drawing commands from the app and efficiently batches
them into GPU textures and vertices for improved performance.

At the top level, MulleUI has the UIView class which provides the window and
view hierarchy. During rendering, this UIView hierarchy is flattened into an
array of CALayers.

The CALayer class wraps the underlying nanovg drawing API to provide
CoreAnimation-style rendering. The array of CALayers is passed to nanovg to
issue the actual draw commands.


### An event flow

The operating system detects a mouse button press event and calls the mouse
button callback function registered by the UIEvent class.

Inside this callback, the UIEvent class creates a new UIMouseButtonEvent object
and  initializes it with details like the mouse position, button pressed, and
modifier keys state. This event is then passed to the UIWindow.

The UIWindow then calls its own receiveRetainedEvent: method, passing the new
UIMouseButtonEvent object. This kicks off the event handling and propagation process.

Inside receiveRetainedEvent:, the UIWindow checks if the event target is
itself or if it should be propagated down to a subview. Events like window
resize are handled by the window itself.
For a mouse click, the UIWindow will likely return NO from willHandleEvent:
indicating the event should be passed down the view hierarchy.

The UIWindow iterates through its subviews recursively calling
hitTest:withEvent: to find the deepest UIView that contains the mouse click
location. This hit testing uses pointInside:withEvent: to check each view's
bounds.

Let's say a UIButton deep in the hierarchy returns YES from
pointInside:withEvent:, indicating it should handle the mouse click.
The UIWindow sets that UIButton as the event's target.

Now propagateEvent: is called on the UIButton, passing the UIMouseButtonEvent.
This in turn calls handleEvent: on the UIButton.

In its handleEvent: method, the UIButton can update its own state in response
to the mouse click, like changing from an unchecked to checked appearance.

The UIButton calls setNeedsDisplay on itself to mark that its visual appearance needs updating.

On the next frame, the UIWindow traverses its subview hierarchy and calls
-layout on views marked as needing layout. This recalculates frames etc.

The UIWindow then calls renderInContext: on each subview. The UIButton renders
its updated state into its backing CALayer.

Each UIView's CALayers are added to the render queue. The UIWindow walks this
queue and calls -drawInContext: on each CALayer.

The CALayers issue nanovg draw commands to recreate the framebuffer, which will
now contain the updated UIButton state.

Finally, the new framebuffer is swapped with the previous one. The user now
sees the UIButton's changed state.


### You are here

![Overview](overview.dot.svg)





## Add





### Add MulleUICore as a cmake subproject

In your code include its header:

``` c
#include <MulleUICore/MulleUICore.h>
```

Add MulleUICore and its dependencies to your `CMakeLists.txt` with
[FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html):

``` cmake
include( FetchContent)

include_directories( SYSTEM "${CMAKE_BINARY_DIR}/include")

set( MULLEUIWINDOW_TAG "master" CACHE STRING "branch or tag to fetch MulleUIWindow from")

FetchContent_Declare( MULLEUIWINDOW
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIWindow.git
   GIT_TAG        "${MULLEUIWINDOW_TAG}")
FetchContent_MakeAvailable( MULLEUIWINDOW)

set( MULLEGRAPHICS_TAG "master" CACHE STRING "branch or tag to fetch MulleGraphics from")

FetchContent_Declare( MULLEGRAPHICS
   GIT_REPOSITORY https://github.com/MulleUI/MulleGraphics.git
   GIT_TAG        "${MULLEGRAPHICS_TAG}")
FetchContent_MakeAvailable( MULLEGRAPHICS)

set( MULLE__OBJC__TOOLS_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-tools from")

FetchContent_Declare( MULLE__OBJC__TOOLS
   GIT_REPOSITORY https://github.com/mulle-objc/mulle-objc-tools.git
   GIT_TAG        "${MULLE__OBJC__TOOLS_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__TOOLS)

set( MULLEUICORE_TAG "master" CACHE STRING "branch or tag to fetch MulleUICore from")

FetchContent_Declare( MULLEUICORE
   GIT_REPOSITORY https://github.com/MulleUI/MulleUICore.git
   GIT_TAG        "${MULLEUICORE_TAG}")
FetchContent_MakeAvailable( MULLEUICORE)

target_link_libraries( ${PROJECT_NAME} PUBLIC MulleUICore)
```

Or add to your mulle-sde project with:

``` sh
mulle-sde add github:MulleUI/MulleUICore
```

## Install

Use [mulle-sde](//github.com/mulle-sde) to build and install MulleUICore and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleUICore/archive/latest.tar.gz
```

### Manual Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleUIWindow](https://github.com/MulleUI/MulleUIWindow)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [MulleGraphics](https://github.com/MulleUI/MulleGraphics)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [mulle-objc-tools](https://github.com/mulle-objc/mulle-objc-tools)             | 📒 Lists mulle-objc runtime information contained in executables.

Download the latest [tar](https://github.com/MulleUI/MulleUICore/archive/refs/tags/latest.tar.gz) or [zip](https://github.com/MulleUI/MulleUICore/archive/refs/tags/latest.zip) archive and unpack it.

Install **MulleUICore** into `/usr/local` with [cmake](https://cmake.org):

``` sh
PREFIX_DIR="/usr/local"
cmake -B build                               \
      -DMULLE_SDK_PATH="${PREFIX_DIR}"       \
      -DCMAKE_INSTALL_PREFIX="${PREFIX_DIR}" \
      -DCMAKE_PREFIX_PATH="${PREFIX_DIR}"    \
      -DCMAKE_BUILD_TYPE=Release &&
cmake --build build --config Release &&
cmake --install build --config Release
```


## Author

[Nat!](https://mulle-kybernetik.com/weblog) for Mulle kybernetiK  



