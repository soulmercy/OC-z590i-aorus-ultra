/*
 * SSDT-XPRW: fix instant wake from S3
 *           (Wake reason: XDCI CNVW / XHC / GLAN, DarkWake [CDNP])
 * Board:    Gigabyte Z590I AORUS ULTRA
 *
 * Requires OpenCore ACPI rename (restricted to DSDT):
 *   Comment        : Change GPRW to XPRW
 *   Find           : 4750525702
 *   Replace        : 5850525702
 *   TableSignature : 4453445400000000
 *
 * Mechanism: every _PRW in the DSDT calls the shared helper GPRW(GPE, level),
 * e.g. XDCI / CNVW / XHC / GLAN all use GPRW (0x6D, 0x04), which permits
 * waking the system from S3 and causes the instant-wake loop.
 * The rename moves the original helper definition to XPRW; this SSDT
 * redefines GPRW at root scope: under Darwin, any wake request routed via
 * GPE 0x6D/0x0D returns level 0 (no wake from S3) while keeping the GPE
 * number for runtime events. All other GPEs pass through to the original
 * XPRW unchanged, so Windows/Linux booted from the same OC are unaffected.
 *
 * NOTE: keep this method NotSerialized. The rename Find pattern
 *       "GPRW 0x02" must only ever match the DSDT's helper definition
 *       (TableSignature is set to DSDT); the definition here carries the
 *       same bytes and relies on that restriction to avoid a name clash.
 */
DefinitionBlock ("", "SSDT", 2, "HACK", "XPRW", 0x00000000)
{
    External (XPRW, MethodObj)

    Method (GPRW, 2, NotSerialized)
    {
        If (_OSI ("Darwin"))
        {
            If ((0x6D == Arg0))
            {
                Return (Package (0x02)
                {
                    0x6D,
                    Zero
                })
            }

            If ((0x0D == Arg0))
            {
                Return (Package (0x02)
                {
                    0x0D,
                    Zero
                })
            }
        }

        Return (XPRW (Arg0, Arg1))
    }
}

// EOF
