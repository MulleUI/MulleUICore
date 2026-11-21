//
//  UIView+CARenderCache.m
//  MulleUICore
//
//  Copyright (c) 2026 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#import "UIView+CARenderCache.h"

#import "import-private.h"


// #define RENDER_DEBUG


//
// Passed to the CGFramebuffer draw function. The view is not retained, but
// the view is guaranteed to be alive for the duration of the offscreen
// render, since it initiated it.
//
struct UIViewCacheRenderInfo
{
   UIView     *view;
   CGPoint    origin;
};


//
// Renders the view (its layers and its whole subtree) into the current
// framebuffer. The transform translation makes the view's contentRect
// appear at 0,0 of the framebuffer.
//
static void   UIViewRenderCache( CGContext *context, CGSize size, void *userinfo)
{
   struct UIViewCacheRenderInfo   *info = userinfo;
   struct UIRenderQueueContext    v;
   struct mulle_pointerarray      queue;

   MULLE_C_UNUSED( size);

   mulle_pointerarray_init( &queue, 0, NULL);

   v.context  = (id <UIGraphicsContext>) context;
   v.xform    = CGAffineTransformMakeTranslation( CGPointMake( -info->origin.x, -info->origin.y));
   v.clipRect = CGRectMake( -INFINITY, -INFINITY, INFINITY, INFINITY);
   v.alpha    = 1.0;

   [info->view createRenderQueue:&queue
                         context:&v];
   [context renderObjects:&queue];

   mulle_pointerarray_done( &queue);
}


@implementation UIView( CARenderCache)

// renders the view, if -needsCaching is set, into an offscreen framebuffer
// and uses that as the _cacheLayer. Only the concrete CGContext can create
// such offscreen framebuffers, on a pure "null" context nothing happens.
- (void) createRenderCacheWithContext:(id <UIGraphicsContext>) context
                            frameInfo:(struct CGFrameInfo *) info
{
   struct UIViewCacheRenderInfo   cacheInfo;
   CAImageLayer                   *cacheLayer;
   CGFramebuffer                  *framebuffer;
   CGContext                      *cgContext;
   CGColor                        clear;
   CGPixelSize                    bitmapSize;
   CGRect                         rect;

   MULLE_C_UNUSED( info);

   if( ! [context isKindOfClass:[CGContext class]])
      return;

   cgContext = (CGContext *) context;

   rect = [self contentRect];
   if( rect.size.width < 1.0 || rect.size.height < 1.0)
      return;

   bitmapSize     = CGPixelSizeMakeWithSize( rect.size);
   cacheInfo.view = self;
   cacheInfo.origin = rect.origin;

   clear = CGColorMakeWithRGBA( 0.0, 0.0, 0.0, 0.0);
   framebuffer = [CGFramebuffer framebufferWithBitmapSize:bitmapSize
                                         backgroundColor:clear
                                            drawFunction:UIViewRenderCache
                                                userInfo:&cacheInfo
                                          nameUTF8String:NULL
                                                 context:cgContext];
   if( ! framebuffer)
   {
      // try again next frame (a null context never succeeds)
      return;
   }

#ifdef RENDER_DEBUG
   fprintf( stderr, "%s cached %s\n", __PRETTY_FUNCTION__, [self nameUTF8String]);
#endif

   cacheLayer = [[CAImageLayer alloc] initWithImage:framebuffer];
   [cacheLayer setFrame:rect];
   [cacheLayer setNameUTF8String:[self nameUTF8String]];

   // the setter is the property, which sets _needsCaching = NO
   [self setNeedsCaching:NO];

   // _cacheLayer is not released by dealloc, it is autoreleased in -finalize
   _cacheLayer = (id <UILayer>) cacheLayer;
}


- (void) updateRenderCachesWithContext:(id <UIGraphicsContext>) context
                             frameInfo:(struct CGFrameInfo *) info
{
   UIView   *subview;

   // bottom up, so that subviews can already be cached when the superview
   // renders its subtree
   UIViewSubviewsFor( self, subview)
   {
      [subview updateRenderCachesWithContext:context
                                   frameInfo:info];
   }

   if( [self needsCaching])
      [self createRenderCacheWithContext:context
                               frameInfo:info];
}

@end
