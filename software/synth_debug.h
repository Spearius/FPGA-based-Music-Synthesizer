
#ifndef SYNTH_DEBUG_H
#define SYNTH_DEBUG_H

#include "xgpio.h"        // Provides AXI GPIO functions.
#include "xil_printf.h"   // Prints diagnostic messages.
#include "xstatus.h"      // Provides success and failure constants.
#include "sleep.h"        // Provides microsecond delays.

#define DEBUG_NOTE_E4 330       // E4 test frequency.
#define DEBUG_NOTE_E5 659       // E5 test frequency.
#define DEBUG_NOTE_COUNT 10     // Number of bell requests to test.
#define DEBUG_ACK_TIMEOUT 1000  // Maximum acknowledgment checks.

#define DEBUG_DRUM_KICK 0x1     // Kick command bit.
#define DEBUG_DRUM_CLAP 0x2     // Clap command bit.
#define DEBUG_DRUM_HIHAT 0x4    // Hi-hat command bit.
#define DEBUG_DRUM_MODE 0x8     // Enables Vitis drum control.

// Wait until the bell controller acknowledges the requested value.
static int synth_debug_wait_ack(XGpio *control, u32 expected)
{
    unsigned int count;
    u32 ack;

    for (count = 0; count < DEBUG_ACK_TIMEOUT; count++)
    {
        // Read the acknowledgment from GPIO channel 2.
        ack = XGpio_DiscreteRead(control, 2) & 0x1;

        // Return success when the acknowledgment matches.
        if (ack == expected)
        {
            return XST_SUCCESS;
        }

        // Wait one millisecond before checking again.
        usleep(1000);
    }

    return XST_FAILURE;
}

// Send a drum command, then clear it to allow future hits.
static void synth_debug_drum(XGpio *drums, u32 command, const char *name)
{
    // Identify the instrument being tested.
    xil_printf("Testing %s...\r\n", name);

    // Enable Vitis mode and trigger the selected drum.
    XGpio_DiscreteWrite(drums, 1, DEBUG_DRUM_MODE | command);

    // Hold the command for 20 milliseconds.
    usleep(20000);

    // Clear the trigger bits while keeping Vitis mode enabled.
    XGpio_DiscreteWrite(drums, 1, DEBUG_DRUM_MODE);

    // Allow the sound to finish before the next test.
    usleep(400000);

    xil_printf("%s command completed.\r\n", name);
}

// Run diagnostics using GPIO instances initialized by main.c.
static int synth_debug_run(XGpio *note, XGpio *control,
                           XGpio *drums, u32 *request_bit)
{
    int status = XST_SUCCESS;
    unsigned int i;
    u32 request;
    u32 frequency;

    xil_printf("\r\n");
    xil_printf("========================================\r\n");
    xil_printf("      FPGA SYNTHESIZER DIAGNOSTICS\r\n");
    xil_printf("========================================\r\n");

    // ***
    // CONFIGURE GPIO PERIPHERALS
    // ***

    xil_printf("Debug 1: Configuring Note GPIO...\r\n");
    XGpio_SetDataDirection(note, 1, 0x0);

    xil_printf("Debug 2: Configuring Control GPIO...\r\n");
    XGpio_SetDataDirection(control, 1, 0x0);

    xil_printf("Debug 3: Configuring Acknowledgment GPIO...\r\n");
    XGpio_SetDataDirection(control, 2, 0x1);

    xil_printf("Debug 4: Configuring Drum GPIO...\r\n");
    XGpio_SetDataDirection(drums, 1, 0x0);

    // ***
    // ENABLE VITIS CONTROL
    // ***

    xil_printf("Debug 5: Enabling Vitis control...\r\n");

    // Read the FPGA's current acknowledgment state.
    // Match the request bit to avoid an unintended note trigger.
    request = XGpio_DiscreteRead(control, 2) & 0x1;

    // Enable Vitis bell mode without requesting another note.
    XGpio_DiscreteWrite(control, 1, 0x1 | (request << 1));

    // Enable Vitis drum mode without triggering percussion.
    XGpio_DiscreteWrite(drums, 1, DEBUG_DRUM_MODE);

    // Allow the control signals to synchronize.
    usleep(10000);

    // ***
    // VERIFY INITIAL HANDSHAKE
    // ***

    xil_printf("Debug 6: Checking initial acknowledgment...\r\n");

    if (synth_debug_wait_ack(control, request) != XST_SUCCESS)
    {
        xil_printf("ERROR: Initial acknowledgment timeout.\r\n");
        status = XST_FAILURE;
    }

    else
    {
        xil_printf("Initial acknowledgment: %d\r\n", (int)request);
    }

    // ***
    // TEST DIFFERENT BELL FREQUENCIES
    // ***

    if (status == XST_SUCCESS)
    {
        xil_printf("Debug 7: Testing ten bell requests...\r\n");
        xil_printf("Alternating E4 (330 Hz) and E5 (659 Hz).\r\n");

        for (i = 0; i < DEBUG_NOTE_COUNT; i++)
        {
            // Alternate between E4 and E5.
            if ((i % 2) == 0)
            {
                frequency = DEBUG_NOTE_E4;
            }

            else
            {
                frequency = DEBUG_NOTE_E5;
            }

            // Display the selected test frequency.
            xil_printf("\r\nBell Note %d\r\n", (int)(i + 1));
            xil_printf("Sending frequency: %d Hz\r\n", (int)frequency);

            // Write the frequency to AXI GPIO 0.
            XGpio_DiscreteWrite(note, 1, frequency);

            // Allow the frequency signal to settle.
            usleep(1000);

            // Toggle the request bit for the new note.
            request ^= 1;

            // Enable Vitis bell mode and send the request.
            XGpio_DiscreteWrite(control, 1, 0x1 | (request << 1));

            // Wait for the FPGA to acknowledge the new request.
            if (synth_debug_wait_ack(control, request) != XST_SUCCESS)
            {
                xil_printf("ERROR: Bell note %d timed out.\r\n",
                           (int)(i + 1));

                status = XST_FAILURE;
                break;
            }

            // Confirm the FPGA acknowledged the request.
            xil_printf("Bell Note %d: %d Hz acknowledged.\r\n",
                       (int)(i + 1), (int)frequency);

            // Wait half a second before sending the next note.
            usleep(500000);
        }
    }

    // ***
    // TEST PERCUSSION
    // ***

    if (status == XST_SUCCESS)
    {
        xil_printf("\r\n");
        xil_printf("Debug 8: Testing percussion...\r\n");

        // Test the kick drum.
        synth_debug_drum(drums, DEBUG_DRUM_KICK, "KICK");

        // Test the clap.
        synth_debug_drum(drums, DEBUG_DRUM_CLAP, "CLAP");

        // Test the hi-hat.
        synth_debug_drum(drums, DEBUG_DRUM_HIHAT, "HI-HAT");

        // Test the kick and hi-hat together.
        synth_debug_drum(drums,
                         DEBUG_DRUM_KICK | DEBUG_DRUM_HIHAT,
                         "KICK + HI-HAT");
    }

    // ***
    // KEEP AUTOMATIC PLAYBACK DISABLED
    // ***

    xil_printf("\r\n");
    xil_printf("Debug 9: Keeping Vitis mode enabled...\r\n");

    // Preserve the final request state without triggering a new note.
    XGpio_DiscreteWrite(control, 1, 0x1 | (request << 1));

    // Keep software drum control enabled with no trigger bits.
    XGpio_DiscreteWrite(drums, 1, DEBUG_DRUM_MODE);

    // Preserve the request bit for the music program in main.c.
    *request_bit = request;

    // Allow the control signals to synchronize.
    usleep(10000);

    // ***
    // DIAGNOSTIC RESULTS
    // ***

    if (status == XST_SUCCESS)
    {
        xil_printf("\r\n");
        xil_printf("DIAGNOSTICS COMPLETE: No software errors detected.\r\n");
        xil_printf("Verify that E4 and E5 produced different pitches.\r\n");
        xil_printf("Check headphones to verify percussion sounds.\r\n");
    }

    else
    {
        xil_printf("\r\n");
        xil_printf("DIAGNOSTICS FAILED: Check the messages above.\r\n");
    }

    return status;
}

#endif
