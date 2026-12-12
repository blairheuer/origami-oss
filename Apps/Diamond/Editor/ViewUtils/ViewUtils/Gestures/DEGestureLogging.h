/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

/**
 * @file DEGestureLogging.h
 * @brief Debugging infrastructure for gesture recognizer state tracking.
 *
 * Provides macros and helper functions to log gesture recognizer events and state
 * transitions. Useful for debugging issues like gestures getting stuck in
 * NSGestureRecognizerStatePossible, which can block other gestures (e.g., zoom).
 *
 * USAGE:
 * 1. Subclass DELoggable* instead of NS* gesture recognizers
 * 2. Set DE_GESTURE_LOGGING_ENABLED to 1 to enable logging
 * 3. Use -log: method in subclasses for custom logging
 *
 * LOG FORMAT: [Gesture][ViewClass][GestureClass] event GestureInfo
 * Example: [Gesture][DEPatchEditorView][DESpaceDraggingGestureRecognizer] mouseDown ...
 *
 * @see DELoggableGestureRecognizer
 * @see DELoggableClickGestureRecognizer
 * @see DELoggablePanGestureRecognizer
 * @see DELoggablePressGestureRecognizer
 */

#import <AppKit/AppKit.h>
#import <Log/DLog.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Set to 1 to enable gesture logging, 0 to disable.
 * Logging is only active in DEBUG builds when this is enabled.
 */
#define DE_GESTURE_LOGGING_ENABLED 0

/**
 * Logs gesture events with tags and optional gesture recognizer info.
 * Only logs when DE_GESTURE_LOGGING_ENABLED is 1 and in DEBUG builds.
 *
 * @param tags Array of strings used as log tags (e.g., view class, gesture class)
 * @param text Description of the event being logged
 * @param gestures Optional array of gesture recognizers to include in the log
 */
static inline void
DELogGesture(NSArray<NSString *> *tags, NSString *text, NSArray<NSGestureRecognizer *> *_Nullable gestures)
{
#if DEBUG && DE_GESTURE_LOGGING_ENABLED
  NSString *gesturesText = @"";
  if (gestures) {
    NSArray<NSString *> *gestureTexts = [gestures map:^id _Nullable(NSGestureRecognizer *_Nonnull g) {
      return [NSString stringWithFormat:@"%@(v:%@)(s:%@)", g.className, g.view.className, @(g.state)];
    }];
    gesturesText = [gestureTexts componentsJoinedByString:@"->"];
  }

  NSString *tagString = [NSString stringWithFormat:@"[%@]", [tags componentsJoinedByString:@"]["]];

  // Using NSLog instead of DLog because DLog is too verbose
  NSLog(@"[Gesture]%@ %@ %@", tagString, text, gesturesText);
#endif
}

/**
 * Convenience function to log gesture events from a view's perspective.
 * Tags the log with the view's class name.
 *
 * @param view The view to tag the log with
 * @param text Description of the event being logged
 * @param gestures Optional array of gesture recognizers to include in the log
 */
static inline void DELogGestureForView(NSView *view, NSString *text, NSArray<NSGestureRecognizer *> *_Nullable gestures)
{
  DELogGesture(@[ NSStringFromClass(view.class) ], text, gestures);
}

/**
 Macro to add gesture logging to any NSGestureRecognizer subclass.
 Include this in the @implementation block of your gesture recognizer.
 Logging calls are compiled out in release builds or when DE_GESTURE_LOGGING_ENABLED is 0.
 */
// clang-format off
#define DE_GESTURE_LOGGING_INTERFACE \
        - (void)log:(NSString *)text; \
        - (void)log:(NSString *)text gestures:(nullable NSArray<NSGestureRecognizer *> *)gestures; \

#define DE_GESTURE_LOGGING_IMPLEMENTATION                                                                           \
        - (void)mouseDown:(NSEvent *)event                                                                                 \
        {                                                                                                                 \
          [super mouseDown:event];                                                                                        \
          [self _deLog:[NSString stringWithFormat:@"mouseDown %@", event]];                                               \
        }                                                                                                                 \
                                                                                                                    \
        - (void)mouseCancelled:(NSEvent *)event                                                                            \
        {                                                                                                                 \
          [super mouseCancelled:event];                                                                                   \
          [self _deLog:@"mouseCancelled"];                                                                                \
        }                                                                                                                 \
                                                                                                                    \
        - (void)mouseDragged:(NSEvent *)event                                                                              \
        {                                                                                                                 \
          [super mouseDragged:event];                                                                                     \
          [self _deLog:@"mouseDragged"];                                                                                  \
        }                                                                                                                 \
                                                                                                                    \
        - (void)mouseUp:(NSEvent *)event                                                                                   \
        {                                                                                                                 \
          [super mouseUp:event];                                                                                          \
          [self _deLog:[NSString stringWithFormat:@"mouseUp %@", @(self.state)]];                                         \
        }                                                                                                                 \
                                                                                                                    \
        - (void)magnifyWithEvent:(NSEvent *)event                                                                          \
        {                                                                                                                 \
          [super magnifyWithEvent:event];                                                                                 \
          [self _deLog:[NSString stringWithFormat:@"magnifyWithEvent %@", event]];                                        \
        }                                                                                                                 \
                                                                                                                    \
        - (void)setState:(NSGestureRecognizerState)state                                                                   \
        {                                                                                                                 \
          [self _deLog:[NSString stringWithFormat:@"state: %@ to %@", @(self.state), @(state)]];                          \
          [super setState:state];                                                                                         \
        }                                                                                                                 \
                                                                                                                    \
        - (void)reset                                                                                                      \
        {                                                                                                                 \
          [super reset];                                                                                                  \
          [self _deLog:[NSString stringWithFormat:@"reset %@", @(self.state)]];                                           \
        }                                                                                                                 \
                                                                                                                    \
        - (BOOL)shouldBeRequiredToFailByGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer                    \
        {                                                                                                                 \
          BOOL result = [super shouldBeRequiredToFailByGestureRecognizer:otherGestureRecognizer];                         \
          if (result) {                                                                                                   \
            [self _deLog:@"shouldBeRequiredToFailByGestureRecognizer" gestures:@[otherGestureRecognizer]];              \
          }                                                                                                               \
          return result;                                                                                                  \
        }                                                                                                                 \
                                                                                                                    \
        - (BOOL)shouldRequireFailureOfGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer                      \
        {                                                                                                                 \
          BOOL result = [super shouldRequireFailureOfGestureRecognizer:otherGestureRecognizer];                           \
          if (result) {                                                                                                   \
            [self _deLog:@"shouldRequireFailureOfGestureRecognizer" gestures:@[otherGestureRecognizer]];                \
          }                                                                                                               \
          return result;                                                                                                  \
        }                                                                                                                 \
                                                                                                                    \
        - (void)_deLog:(NSString *)text                                                                                    \
        {                                                                                                                 \
          [self _deLog:text gestures:nil];                                                                                \
        }                                                                                                                 \
                                                                                                                    \
        - (void)_deLog:(NSString *)text gestures:(NSArray<NSGestureRecognizer *> *_Nullable)gestures                       \
        {                                                                                                                 \
          NSString *viewClass = self.view ? NSStringFromClass(self.view.class) : @"(no view)";                            \
          DELogGesture(@[viewClass, NSStringFromClass(self.class)], text, gestures);                                       \
        }                                                                                                                 \
                                                                                                                    \
        - (void)log:(NSString *)text                                                                                       \
        {                                                                                                                 \
          [self _deLog:text];                                                                                             \
        }                                                                                                                 \
                                                                                                                    \
        - (void)log:(NSString *)text gestures:(NSArray<NSGestureRecognizer *> *_Nullable)gestures                          \
        {                                                                                                                 \
          [self _deLog:text gestures:gestures];                                                                           \
        }

// clang-format on

NS_ASSUME_NONNULL_END
