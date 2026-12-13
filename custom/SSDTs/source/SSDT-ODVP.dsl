/*
 * SSDT-ODVP - byte-safe replacement for HP's DPTF \_SB.IETM.ODVP
 * (HP EliteBook x360 1040 G8, macOS). Config v60.3, 2026-12-06.
 *
 * The original (SSDT "DptfTabl") reads EC0.ACPR (16-bit, EC 0xF9) and
 * EC0.BDC x EC0.BDV (16-bit, 0x89 / 0x95). At EC0._REG time macOS's EC
 * handler rejects 16-bit reads, so _REG -> ECRI -> PRIT -> ODVP aborts
 * and UDTS / G40E never run. This copy is the original logic unchanged
 * except that those fields are read as two 8-bit bytes (ACPR via its own
 * 2-byte region; BDC/BDV via SSDT-BATT's GBDC/GBDV). It fills the same
 * \_SB.IETM.ODVX package.
 *
 * Requires the OpenCore ACPI patch in SSDT "DptfTabl" (definition only):
 *   ODVP -> XDVP   Find 14 47 19 4F 44 56 50 08  Replace 14 47 19 58 44 56 50 08
 */
DefinitionBlock ("", "SSDT", 2, "G8X", "ODVPFIX", 0x00001000)
{
    External (_SB_.IETM, DeviceObj)
    External (_SB_.IETM.ODVX, PkgObj)
    External (_SB_.PC00.LPCB.EC0_, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.BATP, FieldUnitObj)
    External (_SB_.PC00.LPCB.EC0_.ECMX, MutexObj)
    External (_SB_.PC00.LPCB.EC0_.GBDC, MethodObj)    // SSDT-BATT
    External (_SB_.PC00.LPCB.EC0_.GBDV, MethodObj)    // SSDT-BATT
    External (G25F, FieldUnitObj)
    External (HPID, FieldUnitObj)
    External (ODV0, IntObj)
    External (ODV1, IntObj)
    External (ODV3, IntObj)
    External (ODV5, IntObj)
    External (ODV6, IntObj)
    External (ODV7, IntObj)
    External (ODV9, IntObj)
    External (ODVB, IntObj)
    External (ODVC, IntObj)

    Scope (\_SB.PC00.LPCB.EC0)
    {
        OperationRegion (ACPD, EmbeddedControl, 0xF9, 0x02)
        Field (ACPD, ByteAcc, NoLock, Preserve)
        {
            AQ00,   8,
            AQ01,   8
        }
    }

    Scope (\_SB.IETM)
    {
        Method (ODVP, 0, Serialized)
        {
            ODVX [Zero] = \ODV0
            ODVX [One] = \ODV1
            ODVX [0x02] = \G25F
            ODVX [0x03] = \ODV3
            ODVX [0x04] = (\HPID & 0xFF)
            ODVX [0x05] = \ODV5
            ODVX [0x06] = \ODV6
            ODVX [0x07] = \ODV7
            Acquire (\_SB.PC00.LPCB.EC0.ECMX, 0xFFFF)
            ODVX [0x08] = (\_SB.PC00.LPCB.EC0.AQ00 | (\_SB.PC00.LPCB.EC0.AQ01 << 0x08))
            Release (\_SB.PC00.LPCB.EC0.ECMX)
            ODVX [0x09] = \ODV9
            Acquire (\_SB.PC00.LPCB.EC0.ECMX, 0xFFFF)
            If ((\_SB.PC00.LPCB.EC0.BATP == One))
            {
                ODVX [0x0A] = ((\_SB.PC00.LPCB.EC0.GBDC () * \_SB.PC00.LPCB.EC0.GBDV ()) / 0x000F4240)
            }
            Else
            {
                ODVX [0x0A] = Zero
            }

            Release (\_SB.PC00.LPCB.EC0.ECMX)
            ODVX [0x0B] = \ODVB
            ODVX [0x0C] = \ODVC
            Return (ODVX)
        }
    }
}
