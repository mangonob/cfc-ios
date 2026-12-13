#ifndef CFC_CIMBAR_H
#define CFC_CIMBAR_H
#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

enum { CFCFileLimit = 64 * 1024 * 1024 };
typedef struct CFCReceiver CFCReceiver;
typedef struct CFCTransmitter CFCTransmitter;

typedef struct {
    int mode;           // 0 = auto, 4 = 4C, 66 = Bu, 67 = Bm, 68 = B
    size_t receivedBytes; // Unique fountain payload, capped at packed stream size.
    size_t totalBytes;
    int state;          // 0 = scanning, 1 = complete, -1 = invalid, -2 = too large
    uint32_t transferID;
    const char *name;
    const uint8_t *data;
    size_t length;
} CFCResult;

// Each handle is confined to one serial executor. Result bytes belong to the
// handle and must be copied before processing another frame or freeing it.
CFCReceiver *cfc_receiver_create(uint32_t previousID);
void cfc_receiver_destroy(CFCReceiver *receiver);
void cfc_receiver_set_mode(CFCReceiver *receiver, int mode);
CFCResult cfc_receive(CFCReceiver *receiver, const uint8_t *bgra, int width, int height, int stride);

CFCTransmitter *cfc_transmitter_create(const uint8_t *bytes, size_t length, const char *name,
                                       int mode, uint8_t streamID);
void cfc_transmitter_destroy(CFCTransmitter *transmitter);
int cfc_width(const CFCTransmitter *transmitter);
int cfc_height(const CFCTransmitter *transmitter);
int cfc_render(CFCTransmitter *transmitter, uint32_t *pixels, size_t count);

#ifdef __cplusplus
}
#endif
#endif
