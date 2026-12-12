//
//  PFMoveApplication.h, version 1.21
//  LetsMove
//
//  Created by Andy Kim at Potion Factory LLC on 9/17/09
//
//  The contents of this file are dedicated to the public domain.

#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

void PFMoveToApplicationsFolderIfNecessary(void);
void PFMoveToApplicationsFolderIfNecessaryWithInformativeText(NSString *_Nullable informativeText);

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, PFMoveOutcome) {
	PFMoveOutcomeMoved,
	PFMoveOutcomeSwitchedToRunningCopy,
	PFMoveOutcomeDeclined,
	PFMoveOutcomeDeclinedAndSuppressed,
	PFMoveOutcomeAuthorizationCanceled,
	PFMoveOutcomeAuthorizedCopyFailed,
	PFMoveOutcomeTrashExistingFailed,
	PFMoveOutcomeCopyFailed,
};

typedef void (^PFMoveOutcomeHandler)(PFMoveOutcome outcome, BOOL onDiskImage, BOOL needsAuthorization);

void PFMoveToApplicationsFolderIfNecessaryWithInformativeTextAndOutcome(
	NSString *_Nullable informativeText,
	PFMoveOutcomeHandler _Nullable outcomeHandler);

NS_ASSUME_NONNULL_END

#ifdef __cplusplus
}
#endif
