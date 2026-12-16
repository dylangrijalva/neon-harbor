// This path is only reached from the player's explicit opt-in action. Status
// polling stays in Rust, so this completion block never touches GameMaker.
#import <AVFoundation/AVFoundation.h>

void nh_prompt_for_voice(void) {
    if ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio] == AVAuthorizationStatusNotDetermined) {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL allowed) {
            (void)allowed;
        }];
    }
}
