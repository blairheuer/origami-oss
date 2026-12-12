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

#import "DECrashManager.h"

#import <objc/objc-exception.h>
#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <ExceptionHandling/NSExceptionHandler.h>
#import <DiamondPreferences/DEPreferences.h>

@implementation DECrashManager

static objc_exception_preprocessor g_next_preprocessor = nil;

+ (instancetype)sharedInstance
{
  static DECrashManager *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [DECrashManager new];
  });
  return sharedInstance;
}

+ (void)setupWithSessionId:(NSString *)sessionId
{
  [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"NSApplicationCrashOnExceptions"];
  NSExceptionHandler *exceptionHandler = [NSExceptionHandler defaultExceptionHandler];
  // This mask is tricky. If we use NSLogAndHandleEveryExceptionMask then it stops on exceptions that are in a try/catch block. This causes
  // us to crash on safe exceptions, such as the Auto Layout exception that reports unsatisfiable constraints. However, the mask we set here
  // doesn't catch all exceptions. Some still make it to NSApplication reportException: without hitting exception handling.
  exceptionHandler.exceptionHandlingMask =
    NSHandleUncaughtExceptionMask | NSHandleUncaughtSystemExceptionMask | NSHandleUncaughtRuntimeErrorMask;
  // This is a delegate without a protocol. It calls -[exceptionHandler:shouldLogException:mask:] and -[exceptionHandler:shouldHandleException:mask:]

  if (DEPreferences.enableCrashManagerDelegationBugFix) {
    exceptionHandler.delegate = [DECrashManager sharedInstance];
  } else {
    exceptionHandler.delegate = self;
  }

  // Do these after creating the exceptionHandler above!
  DESetupExceptionPreprocessorToReportMustFix();
}

+ (void)reportException:(NSException *)exception
{
  DELogExceptionInfoAndCrash(exception);
}

+ (void)applicationDidBecomeActive
{
}

+ (void)applicationDidResignActive
{
}

#pragma mark - FBExceptionHandler

// NSExceptionHandler delegate method
- (BOOL)exceptionHandler:(NSExceptionHandler *)exceptionHandler
      shouldLogException:(NSException *)exception
                    mask:(NSUInteger)mask
{
  return YES;
}

// NSExceptionHandler delegate method
- (BOOL)exceptionHandler:(NSExceptionHandler *)exceptionHandler
   shouldHandleException:(NSException *)exception
                    mask:(NSUInteger)mask
{
  DELogExceptionInfoAndCrash(exception);
  // not reached
  return NO;
}

#pragma mark - Crash preproccesor functions

static id ObjcExceptionPreprocessor(id e)
{
  if ([e isKindOfClass:[NSException class]]) {
    NSException *exception = e;
    // Filter out this non-crash from Auto Layout
    if (![exception.reason isEqualToString:@"layout constraints are not satisfiable."]) {
      NSArray<NSString *> *callStackSymbols = [NSThread callStackSymbols];
      int throwingSymbolIndex =
        2; // This is the symbol before the exception handling frames, usually. Don't rely on this too much, but still better than nothing
      if (callStackSymbols.count >= 3 && [callStackSymbols[2] containsString:@"[NSException raise:format:]"]) {
        throwingSymbolIndex =
          4; // When using [NSException raise:format:] the interesting callstack frame is at a different index
      }
      NSString *throwingMethod = @"Unknown";
      if (callStackSymbols.count >= throwingSymbolIndex) {
        NSString *throwingSymbol = callStackSymbols[throwingSymbolIndex];
        // Example:
        // 4   AppKit                              0x00007fff382abcfc -[NSView(NSConstraintBasedLayout) engine:willBreakConstraint:dueToMutuallyExclusiveConstraints:] + 235
        // We just want the -[NSView(NSConstraintBasedLayout) engine:willBreakConstraint:dueToMutuallyExclusiveConstraints:]
        NSRegularExpression *methodNameRegex =
          [NSRegularExpression regularExpressionWithPattern:@".*0x[a-z0-9]+ (.*) \\+.*" options:0 error:nil];
        NSTextCheckingResult *match = [methodNameRegex firstMatchInString:throwingSymbol
                                                                  options:0
                                                                    range:NSMakeRange(0, throwingSymbol.length)];
        if (match && match.numberOfRanges >= 2) {
          NSRange methodNameRange = [match rangeAtIndex:1];
          if (methodNameRange.location != NSNotFound) {
            throwingMethod = [throwingSymbol substringWithRange:methodNameRange];
          }
        }
      }
      // The <force_category:%@:force_category> is to make each type of exception a different task in LogView.
      // LogView loves to group all similar exceptions together and only keeps 1 stack trace
      // so we have to try and use heuristics to tell LogView which of these is different
      // from the last. We do that by providing the exception name, the name of the throwing
      // method, and the # of methods in the callstack. Origami is small compared to other FB
      // apps so hopefully we won't be the ones storing too much crash data.
      DECReportMustFix(
        @"Crashing! (probably) on exception %@ with reason %@ <force_category:%@ in %@ - %@:force_category>",
        exception.name,
        exception.reason,
        exception.name,
        throwingMethod,
        @(callStackSymbols.count));
    }
  }

  // Forward to the next preprocessor.
  if (g_next_preprocessor) {
    return g_next_preprocessor(e);
  }

  return e;
}

static void DESetupExceptionPreprocessorToReportMustFix(void)
{
  if (g_next_preprocessor) {
    // There is nothing to do because we have already been registered.
    // Note that other system things, possibly NSExceptionHandler, like
    // to mess with the preprocessor and not honor the chain by calling
    // the previously registered handler. If you are debugging and end
    // up here that might be the problem. We shouldn't just register
    // again because we might create a loop with ourselves.
    return;
  }
  g_next_preprocessor = objc_setExceptionPreprocessor(&ObjcExceptionPreprocessor);
}

void DELogExceptionInfoAndCrash(NSException *exception)
{
  NSLog(@"Uncaught exception %@: %@", exception.name, exception.reason);

  // If we don't quit the app then AppKit will happily keep running with internal state all messed up.
  // The system crash reporter records the abort.

  // TODO: If safe to do, we could try to save at this point. The risk is that we write corrupted
  // state to disk...
  raise(SIGABRT);
}

@end
