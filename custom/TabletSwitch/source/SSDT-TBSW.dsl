/*
 * SSDT-TBSW: tablet-mode switch for the HP EliteBook x360 1040 G8 under macOS.
 * HP's SSDT "TABLETPC" handles the fold sensor in EC queries _Q30/_Q31 and only tells
 * Windows/Linux (Notify HIDD 0xCC/0xCD, gated on a Windows 10 OS identity).
 * OpenCore renames _Q30 -> XQ30 and _Q31 -> XQ31 in that table (TableSignature SSDT,
 * OemTableId TABLETPC). These wrappers run HP's original code first, then, on macOS only,
 * notify our own device so the TabletSwitch kext can read the state.
 * EC0.VBPS (EC 0xF5) bit 6: 1 = laptop, 0 = folded/tablet (Ubuntu 2026-12-06: 0x40 in laptop).
 */
DefinitionBlock ("", "SSDT", 2, "G8", "TBSW", 0x00001000)
{
    External (_SB_.PC00.LPCB.EC0_, DeviceObj)
    External (_SB_.PC00.LPCB.EC0_.ECMX, MutexObj)
    External (_SB_.PC00.LPCB.EC0_.VBPS, FieldUnitObj)
    External (_SB_.PC00.LPCB.EC0_.XQ30, MethodObj)
    External (_SB_.PC00.LPCB.EC0_.XQ31, MethodObj)

    Scope (\_SB.PC00.LPCB.EC0)
    {
        Method (_Q30, 0, Serialized)
        {
            \_SB.PC00.LPCB.EC0.XQ30 ()
            If (_OSI ("Darwin")) { Notify (\_SB.TBSW, 0x80) }
        }

        Method (_Q31, 0, Serialized)
        {
            \_SB.PC00.LPCB.EC0.XQ31 ()
            If (_OSI ("Darwin")) { Notify (\_SB.TBSW, 0x80) }
        }
    }

    Scope (\_SB)
    {
        Device (TBSW)
        {
            Name (_HID, "GTBS0001")
            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin")) { Return (0x0F) }
                Return (Zero)
            }

            // Raw EC byte, for diagnostics.
            Method (RAWS, 0, Serialized)
            {
                Acquire (\_SB.PC00.LPCB.EC0.ECMX, 0xFFFF)
                Local0 = \_SB.PC00.LPCB.EC0.VBPS
                Release (\_SB.PC00.LPCB.EC0.ECMX)
                Return (Local0)
            }

            // 1 = tablet/tent/stand (folded past flat), 0 = laptop.
            Method (TMOD, 0, Serialized)
            {
                If ((RAWS () & 0x40)) { Return (Zero) }
                Return (One)
            }
        }
    }
}
