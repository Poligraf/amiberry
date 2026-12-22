/* PortMidi replacement for the Pandory DX: the device has no MIDI hardware and no ALSA headers to build PortMidi against.
 * Every function Amiberry calls exists and reports "no devices", which is what PortMidi itself reports on a machine
 * without MIDI ports. Not a fake MIDI device: nothing is ever opened, read or written. */
#include <stddef.h>
#include "portmidi.h"
#include "porttime.h"

PmError Pm_Initialize(void) { return pmNoError; }
PmError Pm_Terminate(void) { return pmNoError; }
int Pm_CountDevices(void) { return 0; }
PmDeviceID Pm_GetDefaultInputDeviceID(void) { return pmNoDevice; }
PmDeviceID Pm_GetDefaultOutputDeviceID(void) { return pmNoDevice; }
const PmDeviceInfo *Pm_GetDeviceInfo(PmDeviceID id) { (void)id; return NULL; }
PmError Pm_OpenInput(PortMidiStream **s, PmDeviceID id, void *drv, int32_t n, PmTimeProcPtr t, void *ti)
{ (void)drv; (void)n; (void)t; (void)ti; (void)id; if (s) *s = NULL; return pmInvalidDeviceId; }
PmError Pm_OpenOutput(PortMidiStream **s, PmDeviceID id, void *drv, int32_t n, PmTimeProcPtr t, void *ti, int32_t lat)
{ (void)drv; (void)n; (void)t; (void)ti; (void)lat; (void)id; if (s) *s = NULL; return pmInvalidDeviceId; }
PmError Pm_Close(PortMidiStream *s) { (void)s; return pmNoError; }
PmError Pm_Poll(PortMidiStream *s) { (void)s; return pmNoData; }
int Pm_Read(PortMidiStream *s, PmEvent *buffer, int32_t length) { (void)s; (void)buffer; (void)length; return 0; }
PmError Pm_WriteShort(PortMidiStream *s, PmTimestamp when, PmMessage msg) { (void)s; (void)when; (void)msg; return pmBadPtr; }
PtError Pt_Start(int resolution, PtCallback *cb, void *u) { (void)resolution; (void)cb; (void)u; return ptNoError; }
PtError Pt_Stop(void) { return ptNoError; }
