/*
 * SSDT-EC1213 - byte-safe replacements for HP's EC0.EC12 / EC0.EC13
 * (HP EliteBook x360 1040 G8, macOS). Config v60.2, 2026-12-05.
 *
 * The originals live in SSDT "HP NVTEC" and read 16-bit EC fields
 * (ACPR at 0xF9, BDV at 0x95, BDC at 0x89). At EC0._REG time macOS's EC
 * handler rejects 16-bit reads (AE_BAD_PARAMETER), so _REG -> ECRI -> PRIT
 * aborts in EC12 and the rest of PRIT (EC13, DPTF ODVP notify, UDTS) never
 * runs. These copies keep the original logic but read the fields as two
 * 8-bit bytes. BDC/BDV come from SSDT-BATT's GBDC/GBDV.
 *
 * Requires OpenCore ACPI patches in SSDT "NVTEC" (method definitions only):
 *   EC12 -> XC12   Find 14 42 07 45 43 31 32 00  Replace 14 42 07 58 43 31 32 00
 *   EC13 -> XC13   Find 14 45 0A 45 43 31 33 00  Replace 14 45 0A 58 43 31 33 00
 */
DefinitionBlock ("", "SSDT", 2, "G8X", "EC1213", 0x00001000)
{
    External (_SB_.PC00.LPCB.EC0_, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.ECMX, MutexObj)
    External (_SB_.PC00.LPCB.EC0_.ECRG, IntObj)
    External (_SB_.PC00.LPCB.EC0_.GBDC, MethodObj)    // SSDT-BATT
    External (_SB_.PC00.LPCB.EC0_.GBDV, MethodObj)    // SSDT-BATT

    Scope (\_SB.PC00.LPCB.EC0)
    {
        OperationRegion (ACPB, EmbeddedControl, 0xF9, 0x02)
        Field (ACPB, ByteAcc, NoLock, Preserve)
        {
            AP00,   8,
            AP01,   8
        }

        Method (EC12, 0, NotSerialized)
        {
            Local0 = Zero
            Acquire (ECMX, 0xFFFF)
            If (ECRG)
            {
                Local0 = (AP00 | (AP01 << 0x08))
            }

            Release (ECMX)
            Return (Local0)
        }

        Method (EC13, 0, NotSerialized)
        {
            Local0 = Zero
            Acquire (ECMX, 0xFFFF)
            If (ECRG)
            {
                Local1 = GBDV ()
                Local2 = GBDC ()
                Local0 = (Local1 * Local2)
                Divide (Local0, 0x000F4240, Local3, Local0)
                If ((Local3 >= 0x0007A120))
                {
                    Local0++
                }
            }

            Release (ECMX)
            Return (Local0)
        }
    }
}
