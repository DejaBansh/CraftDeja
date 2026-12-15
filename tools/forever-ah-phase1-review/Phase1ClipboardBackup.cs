using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

// The harness holds every original HGLOBAL format in memory and rejects any
// unsupported format before changing the clipboard. No original data is logged.
public sealed class Phase1ClipboardBackup : NativeWindow, IDisposable
{
    private sealed class Format
    {
        public uint Id;
        public byte[] Bytes;
        public Format(uint id, byte[] bytes) { Id=id; Bytes=bytes; }
    }

    [DllImport("user32.dll",SetLastError=true)] private static extern bool OpenClipboard(IntPtr owner);
    [DllImport("user32.dll")] private static extern bool CloseClipboard();
    [DllImport("user32.dll",SetLastError=true)] private static extern bool EmptyClipboard();
    [DllImport("user32.dll",SetLastError=true)] private static extern uint EnumClipboardFormats(uint previous);
    [DllImport("user32.dll",SetLastError=true)] private static extern IntPtr GetClipboardData(uint format);
    [DllImport("user32.dll",SetLastError=true)] private static extern IntPtr SetClipboardData(uint format, IntPtr data);
    [DllImport("user32.dll")] private static extern IntPtr GetClipboardOwner();
    [DllImport("user32.dll")] private static extern uint GetClipboardSequenceNumber();
    [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    private static extern uint RegisterClipboardFormat(string name);
    [DllImport("kernel32.dll")] private static extern void SetLastError(uint error);
    [DllImport("kernel32.dll",SetLastError=true)] private static extern UIntPtr GlobalSize(IntPtr data);
    [DllImport("kernel32.dll",SetLastError=true)] private static extern IntPtr GlobalAlloc(uint flags, UIntPtr size);
    [DllImport("kernel32.dll",SetLastError=true)] private static extern IntPtr GlobalLock(IntPtr data);
    [DllImport("kernel32.dll")] private static extern bool GlobalUnlock(IntPtr data);
    [DllImport("kernel32.dll")] private static extern IntPtr GlobalFree(IntPtr data);

    private List<Format> original;
    private IntPtr[] restoreHandles;
    private uint sequence;
    private bool changed;

    public Phase1ClipboardBackup()
    {
        CreateHandle(new CreateParams { Caption="CraftDeja offline clipboard test", Parent=new IntPtr(-3) });
        try
        {
            Open();
            try
            {
                original=Read();
                sequence=GetClipboardSequenceNumber();
            }
            finally { CloseClipboard(); }
            restoreHandles=Allocate(original);
        }
        catch { DestroyHandle(); throw; }
    }

    private void Open()
    {
        for (int attempt=0; attempt<12; attempt++)
        {
            if (OpenClipboard(Handle)) return;
            System.Threading.Thread.Sleep(25);
        }
        throw new Win32Exception(Marshal.GetLastWin32Error(),"Clipboard is busy.");
    }

    private static List<Format> Read()
    {
        var formats=new List<Format>();
        ulong total=0;
        uint id=0;
        while (true)
        {
            SetLastError(0);
            id=EnumClipboardFormats(id);
            if (id==0)
            {
                if (Marshal.GetLastWin32Error()!=0) throw new Win32Exception();
                return formats;
            }
            if (id==2 || id==3 || id==9 || id==14 || id==0x80 || id==0x82 || id==0x83 || id==0x8E || (id>=0x200 && id<0x400))
                throw new InvalidOperationException("Unsupported native clipboard format; original preserved.");
            IntPtr data=GetClipboardData(id);
            ulong size=GlobalSize(data).ToUInt64();
            total+=size;
            if (data==IntPtr.Zero || size==0 || size>32*1024*1024 || total>32*1024*1024 || formats.Count>=128)
                throw new InvalidOperationException("Unverified clipboard data; original preserved.");
            IntPtr bytes=GlobalLock(data);
            if (bytes==IntPtr.Zero) throw new Win32Exception();
            try
            {
                var copy=new byte[(int)size];
                Marshal.Copy(bytes,copy,0,copy.Length);
                formats.Add(new Format(id,copy));
            }
            finally { GlobalUnlock(data); }
        }
    }

    private static IntPtr[] Allocate(List<Format> formats)
    {
        var handles=new IntPtr[formats.Count];
        try
        {
            for (int i=0; i<formats.Count; i++)
            {
                byte[] source=formats[i].Bytes;
                handles[i]=GlobalAlloc(2,(UIntPtr)source.Length);
                if (handles[i]==IntPtr.Zero) throw new Win32Exception();
                IntPtr bytes=GlobalLock(handles[i]);
                if (bytes==IntPtr.Zero) throw new Win32Exception();
                try { Marshal.Copy(source,0,bytes,source.Length); }
                finally { GlobalUnlock(handles[i]); }
            }
            return handles;
        }
        catch { Free(handles); throw; }
    }

    private static void Free(IntPtr[] handles)
    {
        foreach (IntPtr handle in handles) if (handle!=IntPtr.Zero) GlobalFree(handle);
    }

    private static void Write(List<Format> formats, IntPtr[] handles)
    {
        if (!EmptyClipboard()) throw new Win32Exception();
        for (int i=0; i<formats.Count; i++)
        {
            if (SetClipboardData(formats[i].Id,handles[i])==IntPtr.Zero) throw new Win32Exception();
            handles[i]=IntPtr.Zero;
        }
    }

    private void Restore()
    {
        Write(original,restoreHandles);
        changed=false;
        List<Format> restored=Read();
        if (restored.Count!=original.Count || original.Any(entry =>
            !restored.Any(actual => actual.Id==entry.Id && actual.Bytes.SequenceEqual(entry.Bytes))))
            throw new InvalidOperationException("Restored clipboard formats differ from the original.");
    }

    public void SetFixture(string text)
    {
        uint history=RegisterClipboardFormat("CanIncludeInClipboardHistory");
        uint cloud=RegisterClipboardFormat("CanUploadToCloudClipboard");
        if (history==0 || cloud==0) throw new Win32Exception();
        var data=new List<Format> {
            new Format(history,new byte[4]),new Format(cloud,new byte[4]),
            new Format(13,Encoding.Unicode.GetBytes(text+"\0"))
        };
        IntPtr[] handles=Allocate(data);
        try
        {
            Open();
            try
            {
                if (changed ? GetClipboardOwner()!=Handle : GetClipboardSequenceNumber()!=sequence)
                    throw new InvalidOperationException("The clipboard changed externally; leaving the new contents alone.");
                changed=true;
                try { Write(data,handles); }
                catch { if (GetClipboardOwner()==Handle) Restore(); throw; }
            }
            finally { CloseClipboard(); }
        }
        finally { Free(handles); }
    }

    public void Dispose()
    {
        try
        {
            if (changed)
            {
                Open();
                try
                {
                    if (GetClipboardOwner()!=Handle)
                        throw new InvalidOperationException("The clipboard changed externally; leaving the new contents alone.");
                    Restore();
                }
                finally { CloseClipboard(); }
            }
        }
        finally { Free(restoreHandles); DestroyHandle(); }
    }
}
