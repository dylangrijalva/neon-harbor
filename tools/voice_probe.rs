//! macOS permission bridge. Audio samples remain in GameMaker.
//! GameMaker external_define expects a real (C double) for each exported result.
use std::ffi::{c_char, c_void};

#[link(name = "AVFoundation", kind = "framework")]
unsafe extern "C" {
    static AVMediaTypeAudio: *mut c_void;
}

#[link(name = "objc")]
unsafe extern "C" {
    fn objc_getClass(name: *const c_char) -> *mut c_void;
    fn sel_registerName(name: *const c_char) -> *mut c_void;
    // +[AVCaptureDevice authorizationStatusForMediaType:] returns NSInteger.
    fn objc_msgSend(class: *mut c_void, selector: *mut c_void, media: *mut c_void) -> isize;
}

#[unsafe(no_mangle)]
pub extern "C" fn nh_voice_permission() -> f64 {
    // SAFETY: AVFoundation is linked into the library. The single Objective-C
    // message has a class receiver, one object argument and an NSInteger result.
    unsafe {
        let class = objc_getClass(c"AVCaptureDevice".as_ptr());
        if class.is_null() || AVMediaTypeAudio.is_null() {
            return -1.0;
        }
        let status = sel_registerName(c"authorizationStatusForMediaType:".as_ptr());
        objc_msgSend(class, status, AVMediaTypeAudio) as f64
    }
}

/// Fail closed on undetermined, restricted, denied and unknown statuses. Even
/// granted permission is insufficient without separate opt-in and held PTT.
#[unsafe(no_mangle)]
pub extern "C" fn nh_voice_gate(permission: f64, opted_in: f64, held: f64) -> f64 {
    if permission == 3.0 && opted_in == 1.0 && held == 1.0 {
        1.0
    } else {
        0.0
    }
}

#[cfg(feature = "permission_prompt")]
unsafe extern "C" {
    fn nh_prompt_for_voice();
}

/// Separate export so a status check cannot prompt or open an input device.
#[cfg(feature = "permission_prompt")]
#[unsafe(no_mangle)]
pub extern "C" fn nh_voice_request() -> f64 {
    if nh_voice_permission() == 0.0 {
        // SAFETY: the linked AVFoundation helper takes no arguments, and its
        // callback never references the caller's stack or the game instance.
        unsafe { nh_prompt_for_voice() };
    }
    nh_voice_permission()
}
