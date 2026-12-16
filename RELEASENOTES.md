## 0.2.0









* document the new `UIView( CARenderCache)` API and `updateRenderCachesWithContext:frameInfo:` in the API reference
* add FetchContent-based instructions for embedding MulleUICore as a CMake subproject
* explain the `changes`/render-cache flow for views marked with `-needsCaching`



* Replace the CMake FetchContent integration section with a `mulle-sde add` example and a `clib install` alternative
* Fix broken mulle-sde links to point to https://mulle-sde.github.io/
* Add a one-line project description at the top of the README


feature: add offscreen render caching for views

* new `UIView+CARenderCache` category renders a view and its whole subtree into an offscreen `CGFramebuffer`, reused as ``_cacheLayer`` to skip per-layer and per-subview drawing
* views opt in via `-setNeedsCaching:`, and `-updateRenderCachesWithContext:frameInfo:` walks bottom-up so subviews are cached before their superview renders
* caching is a no-op on pure "null" contexts, which cannot create offscreen framebuffers



feature: add offscreen render caching for UIViews

* new UIView(CARenderCache) category renders a view marked needsCaching, together with its whole subtree, into an offscreen CGFramebuffer that is then reused as the view's cache layer instead of re-rendering every layer and subview each frame
* new -RGBABytesBitmapOfFramebuffer:allocator: on CGContext returns the RGBA pixel bytes of a framebuffer as a CGBitmap (CGNullContext returns an empty bitmap)
* imageWithFramebuffer:nameUTF8String: now accepts an id `<UIFramebuffer>` instead of id `<UILayer>`


### 0.1.1





* README now explains how to embed MulleUICore without mulle-sde by adding it and its transitive dependencies as git submodules, using `add_subdirectory()` and `target_link_libraries()`
* documents including the umbrella header via `<MulleUICore/MulleUICore.h>`
* relocated existing mulle-sde/clib integration instructions after the new CMake setup


* README now explains how to embed MulleUICore without mulle-sde by adding it and its transitive dependencies as git submodules, using `add_subdirectory()` and `target_link_libraries()`
* documents including the umbrella header via `<MulleUICore/MulleUICore.h>`
* existing mulle-sde add and clib integration instructions retained as alternatives

## 0.1.0




feature: add UIWindow image support for CGNullContext

* CGNullContext now conforms to the UIWindow framebuffer category, returning nil for image queries instead of crashing on the no-backend graphics context
* registered the new CGNullContext/UIWindow class pair in the ObjC dependency loader
