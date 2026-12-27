"
Examples of {{gtPackage:Gt4Llm-Host}}, the operating system as operations use it, and fakes that let other examples run without touching the system.

Most examples run on fake hosts ({{gtClass:GtLFakeHost}}): a host of macOS, Linux or Windows whose effects are faked in memory and recorded, and a Linux /proc in a memory file system, so one scenario runs for all three systems on any machine. The examples of what only a real system does (processes, shells, links, locks, atomic renames) run on this machine's host, with short shell commands and in temporary folders they delete, and those that need POSIX return early elsewhere. They test that:
- one rule refuses what a system has not built, naming the intent, the system and the capability; an unknown system is never treated as POSIX
- each system renders the same intent as its own command and names its files; a process is its pid and its start time, never a pid alone
- a read-only host refuses every change, and every effect of a service goes through the host's gate
- a detached process starts in a process group of its own and inherits no descriptor of the image
- files are written atomically, locks keep their owner, a delete follows no link, and persisted formats bring an older file to the current version

Example classes:
- {{gtClass:GtLHostExamples}}: the host and its services, on fake hosts and on this machine
- {{gtClass:GtLAtomicFileExamples}}: atomic writes and owned locks on the real disk
- {{gtClass:GtLFileFormatExamples}}: file formats, their migrations and durable JSON files, in memory

Fakes and support (no examples of their own):
- {{gtClass:GtLFakeHost}}, {{gtClass:GtLFakeProcesses}}, {{gtClass:GtLFakeHostProcess}}: a host whose effects are faked and recorded, its processes service and its processes
- {{gtClass:GtLExampleVanishingFile}}: a file moved away at a chosen call, as a rotation in another image does
- {{gtClass:GtLExampleSignallingCommand}}: a command that wakes a process in the middle of a spawn
- {{gtClass:GtLExampleLocation}}, {{gtClass:GtLExampleOSPlatform}}: a location in a root of a host, and an operating system no host knows

The examples of the packages built on this one run on GtLFakeHost; some also use GtLFakeProcesses or a subclass of it, while a consumer may fake processes its own way. The journal examples of Gt4Llm-Operations-Examples use GtLExampleVanishingFile: a change to a fake can change their results too.
"
Class {
	#name : 'ManifestGt4LlmHostExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Host-Examples-Manifest',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Manifest'
}
