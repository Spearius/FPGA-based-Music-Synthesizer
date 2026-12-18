
#include "xparameters.h"  // Contains the AXI GPIO device IDs.
#include "xgpio.h"        // Provides AXI GPIO functions.
#include "xil_printf.h"   // Prints messages to the terminal.
#include "xstatus.h"      // Defines success and failure values.
#include "sleep.h"        // Provides microsecond delays.

//#define RUN_SYNTH_DEBUG    // Diagnostic tests if uncommented.

#ifdef RUN_SYNTH_DEBUG
#include "synth_debug.h"  // Contains the optional diagnostic functions.
#endif

#define BPM 60                          // Tempo marked in the sheet music.
#define NUM_BARS 4                      // Four measures shown in the score.
#define BEATS_PER_BAR 4                 // Four quarter-note beats per measure.
#define STEPS_PER_BAR 16                // Sixteenth-note steps per measure.
#define STEP_US (60000000 / (BPM * 4)) // Duration of one sixteenth note.
#define PULSE_US 2000                   // Duration of each drum command.
#define ACK_TIMEOUT 1000                // Maximum acknowledgment checks.

#define DRUM_KICK 0x1                   // Bit 0 triggers the kick.
#define DRUM_CLAP 0x2                   // Bit 1 triggers the clap.
#define DRUM_HIHAT 0x4                  // Bit 2 triggers the hi-hat.
#define DRUM_MODE 0x8                   // Bit 3 enables Vitis drum control.

// Transposed into the treble-clef C5-C6 range (A-flat major).
// Same intervals and rhythms as the original bass-clef melody.
#define NOTE_C5  523                    // C5 (523 Hz).
#define NOTE_DB5 554                    // D-flat 5 (554 Hz).
#define NOTE_EB5 622                    // E-flat 5 (622 Hz).
#define NOTE_F5  698                    // F5 (698 Hz).
#define NOTE_AB5 831                    // A-flat 5 (831 Hz).
#define NOTE_BB5 932                    // B-flat 5 (932 Hz).
#define NOTE_C6  1047                   // C6 (1047 Hz).

XGpio NoteGpio;                         // Sends bell frequencies.
XGpio ControlGpio;                      // Sends bell requests and receives acknowledgment.
XGpio DrumGpio;                         // Sends kick, clap, and hi-hat commands.

u32 request_bit = 0;                    // Tracks the bell request handshake.

// Sixteen-step hip-hop drum pattern.
const u32 drum_pattern[STEPS_PER_BAR] =
{
    DRUM_KICK | DRUM_HIHAT,             // Step 1: Kick and hi-hat.
    0,                                  // Step 2: Rest.
    DRUM_HIHAT,                          // Step 3: Hi-hat.
    DRUM_KICK,                           // Step 4: Extra kick.
    DRUM_CLAP | DRUM_HIHAT,             // Step 5: Clap and hi-hat.
    0,                                  // Step 6: Rest.
    DRUM_KICK | DRUM_HIHAT,             // Step 7: Kick and hi-hat.
    0,                                  // Step 8: Rest.
    DRUM_KICK | DRUM_HIHAT,             // Step 9: Kick and hi-hat.
    0,                                  // Step 10: Rest.
    DRUM_HIHAT,                          // Step 11: Hi-hat.
    DRUM_KICK,                           // Step 12: Extra kick.
    DRUM_CLAP | DRUM_HIHAT,             // Step 13: Clap and hi-hat.
    0,                                  // Step 14: Rest.
    DRUM_KICK | DRUM_HIHAT,             // Step 15: Kick and hi-hat.
    0                                   // Step 16: Rest.
};

// Each melody entry represents one sixteenth-note step.
// A zero means no new note request; it does not silence a ringing bell.
#define QUARTER(note) (note), 0, 0, 0
#define EIGHTH(note) (note), 0
#define SIXTEENTH(note) (note)
#define QUARTER_REST 0, 0, 0, 0
#define EIGHTH_REST 0, 0

// Four 4/4 measures transposed for treble-clef notation.
// Lowest note: C5. Highest note: C6. Each measure is 16 steps.
const u32 bell_melody[] =
{
    // Measure 1:
    SIXTEENTH(NOTE_C6), SIXTEENTH(NOTE_BB5), EIGHTH(NOTE_AB5),
    EIGHTH(NOTE_AB5), EIGHTH(NOTE_AB5),
    SIXTEENTH(NOTE_C5), SIXTEENTH(NOTE_DB5),
    SIXTEENTH(NOTE_EB5), SIXTEENTH(NOTE_F5),
    SIXTEENTH(NOTE_EB5), SIXTEENTH(NOTE_DB5), EIGHTH(NOTE_EB5),

    // Measure 2:
    SIXTEENTH(NOTE_AB5), SIXTEENTH(NOTE_BB5), EIGHTH(NOTE_C6),
    EIGHTH(NOTE_C6), SIXTEENTH(NOTE_C6), SIXTEENTH(NOTE_BB5),
    SIXTEENTH(NOTE_AB5), SIXTEENTH(NOTE_BB5), EIGHTH(NOTE_C6),
    EIGHTH(NOTE_BB5), EIGHTH(NOTE_BB5),

    // Measure 3 (repeats Measure 1):
    SIXTEENTH(NOTE_C6), SIXTEENTH(NOTE_BB5), EIGHTH(NOTE_AB5),
    EIGHTH(NOTE_AB5), EIGHTH(NOTE_AB5),
    SIXTEENTH(NOTE_C5), SIXTEENTH(NOTE_DB5),
    SIXTEENTH(NOTE_EB5), SIXTEENTH(NOTE_F5),
    SIXTEENTH(NOTE_EB5), SIXTEENTH(NOTE_DB5), EIGHTH(NOTE_EB5),

    // Measure 4:
    SIXTEENTH(NOTE_DB5), SIXTEENTH(NOTE_EB5), EIGHTH(NOTE_F5),
    EIGHTH_REST, EIGHTH(NOTE_EB5),
    EIGHTH_REST, EIGHTH(NOTE_DB5), QUARTER_REST
};

#define MELODY_STEP_COUNT (sizeof(bell_melody) / sizeof(bell_melody[0]))

// Keep the FPGA under Vitis control without requesting another sound.
static void keep_vitis_mode_idle(void)
{
    XGpio_DiscreteWrite(&ControlGpio, 1, 0x1 | (request_bit << 1));
    XGpio_DiscreteWrite(&DrumGpio, 1, DRUM_MODE);
}

// Send a bell note to the FPGA and wait for acknowledgment.
int play_bell(u32 frequency)
{
    u32 ack;
    unsigned int count;

    // Write the selected note frequency to AXI GPIO 0.
    XGpio_DiscreteWrite(&NoteGpio, 1, frequency);

    // Allow the frequency signal to settle before requesting capture.
    usleep(1000);

    // Toggle the request bit to indicate a new bell note.
    request_bit ^= 1;

    // Enable Vitis bell mode and send the request bit.
    XGpio_DiscreteWrite(&ControlGpio, 1, 0x1 | (request_bit << 1));

    // Wait for the FPGA to acknowledge the note.
    for (count = 0; count < ACK_TIMEOUT; count++)
    {
        ack = XGpio_DiscreteRead(&ControlGpio, 2) & 0x1;

        if (ack == request_bit)
        {
            return XST_SUCCESS;
        }

        usleep(1000);
    }

    return XST_FAILURE;
}

int main()
{
    int status;
    int bar;
    int step;
    u32 frequency;
    unsigned int melody_index = 0;

    // ***
    // INITIALIZE CONTROL SIGNALS AS EARLY AS POSSIBLE
    // ***

    request_bit = 0;
    status = XGpio_Initialize(&ControlGpio, XPAR_AXI_GPIO_1_DEVICE_ID);

    if (status != XST_SUCCESS)
    {
        xil_printf("ERROR: Control GPIO initialization failed.\r\n");
        return XST_FAILURE;
    }

    XGpio_SetDataDirection(&ControlGpio, 1, 0x0);
    XGpio_SetDataDirection(&ControlGpio, 2, 0x1);
    XGpio_DiscreteWrite(&ControlGpio, 1, 0x1);

    // Initialize drum control and disable automatic drum playback.
    status = XGpio_Initialize(&DrumGpio, XPAR_AXI_GPIO_DRUMS_DEVICE_ID);

    if (status != XST_SUCCESS)
    {
        xil_printf("ERROR: Drum GPIO initialization failed.\r\n");
        return XST_FAILURE;
    }

    XGpio_SetDataDirection(&DrumGpio, 1, 0x0);
    XGpio_DiscreteWrite(&DrumGpio, 1, DRUM_MODE);

    // Initialize the frequency data channel.
    status = XGpio_Initialize(&NoteGpio, XPAR_AXI_GPIO_0_DEVICE_ID);

    if (status != XST_SUCCESS)
    {
        xil_printf("ERROR: Note GPIO initialization failed.\r\n");
        return XST_FAILURE;
    }

    XGpio_SetDataDirection(&NoteGpio, 1, 0x0);
    XGpio_DiscreteWrite(&NoteGpio, 1, 0x0);

    // Allow Vitis mode signals to synchronize.
    usleep(10000);

    xil_printf("\r\n");
    xil_printf("***\r\n");
    xil_printf("       FPGA MUSIC SYNTHESIZER\r\n");
    xil_printf("***\r\n");
    xil_printf("All AXI GPIO peripherals initialized.\r\n");
    xil_printf("Vitis modes enabled; automatic music disabled.\r\n");

    // ***
    // OPTIONAL DEBUGGING
    // ***

#ifdef RUN_SYNTH_DEBUG

    xil_printf("\r\nStarting diagnostic tests...\r\n");

    status = synth_debug_run(&NoteGpio, &ControlGpio,
                             &DrumGpio, &request_bit);

    if (status != XST_SUCCESS)
    {
        xil_printf("ERROR: Diagnostic tests failed.\r\n");
        keep_vitis_mode_idle();
        return XST_FAILURE;
    }

    xil_printf("Diagnostics passed. Starting music program...\r\n");

#endif

    // ***
    // ENABLE VITIS MUSIC CONTROL
    // ***

    keep_vitis_mode_idle();

    usleep(10000);

    xil_printf("\r\nVitis Music Mode Enabled.\r\n");
    xil_printf("Tempo: %d BPM\r\n", BPM);
    xil_printf("Playing %d measures...\r\n", NUM_BARS);
    xil_printf("Starting the four-measure treble-clef melody and drums...\r\n");

    // ***
    // PLAY THE HIP-HOP RHYTHM AND BELL MELODY
    // ***

    for (bar = 0; bar < NUM_BARS; bar++)
    {
        xil_printf("Playing Measure %d of %d\r\n", bar + 1, NUM_BARS);

        for (step = 0; step < STEPS_PER_BAR; step++)
        {
            // Read the current sixteenth-note position.
            frequency = bell_melody[melody_index];

            // Never send a zero-frequency note request.
            if (frequency != 0)
            {
                status = play_bell(frequency);

                if (status != XST_SUCCESS)
                {
                    xil_printf("ERROR: Bell acknowledgment timeout.\r\n");

                    keep_vitis_mode_idle();

                    return XST_FAILURE;
                }
            }

            // Advance even when the current value is zero.
            melody_index = (melody_index + 1) % MELODY_STEP_COUNT;

            // Send the percussion hits for this step.
            XGpio_DiscreteWrite(&DrumGpio, 1,
                               DRUM_MODE | drum_pattern[step]);

            usleep(PULSE_US);

            // Clear drum triggers to allow the next hit.
            XGpio_DiscreteWrite(&DrumGpio, 1, DRUM_MODE);

            // Wait until the next sixteenth-note step.
            usleep(STEP_US - PULSE_US);
        }
    }

    // ***
    // FINISH WITHOUT RESTARTING AUTOMATIC PLAYBACK
    // ***

    xil_printf("Four-measure melody completed.\r\n");

    keep_vitis_mode_idle();
    usleep(10000);

    xil_printf("Playback stopped. Automatic music remains disabled.\r\n");

    // ***
    // PROGRAM COMPLETE
    // ***

    xil_printf("\r\n");
    xil_printf("***\r\n");
    xil_printf("      MUSIC PROGRAM COMPLETE\r\n");
    xil_printf("***\r\n");

    return XST_SUCCESS;
}
