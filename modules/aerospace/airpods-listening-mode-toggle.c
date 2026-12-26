#include <CoreAudio/CoreAudio.h>
#include <stdio.h>

enum { NOISE_CANCELLATION = 2, TRANSPARENCY = 3 };

int main(void) {
  AudioObjectPropertyAddress output = {kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
  AudioObjectPropertyAddress listening_mode = {'lstm', kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
  AudioDeviceID device = kAudioObjectUnknown;
  UInt32 size = sizeof device;
  OSStatus status = AudioObjectGetPropertyData(kAudioObjectSystemObject, &output, 0, NULL, &size, &device);
  if (status != noErr) {
    fprintf(stderr, "cannot read the default output device: %d\n", (int)status);
    return 1;
  }

  UInt32 mode = 0;
  size = sizeof mode;
  status = AudioObjectGetPropertyData(device, &listening_mode, 0, NULL, &size, &mode);
  if (status != noErr) {
    fprintf(stderr, "the default output device has no listening mode: %d\n", (int)status);
    return 1;
  }

  mode = mode == TRANSPARENCY ? NOISE_CANCELLATION : TRANSPARENCY;
  status = AudioObjectSetPropertyData(device, &listening_mode, 0, NULL, sizeof mode, &mode);
  if (status != noErr) {
    fprintf(stderr, "cannot set the listening mode: %d\n", (int)status);
    return 1;
  }
  return 0;
}
