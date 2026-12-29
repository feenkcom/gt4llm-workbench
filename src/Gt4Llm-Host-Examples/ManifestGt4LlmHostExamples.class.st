"
Examples of {{gtPackage:Gt4Llm-Host}}, and the fakes that let the examples of the packages above it run without touching the system.

Most examples run on fake hosts ({{gtClass:GtLFakeHost}}), so one scenario runs for macOS, Linux and Windows on any machine; what only a real system does (processes, shells, links, locks, atomic renames) runs on this machine's host in temporary folders, and returns early where it is not POSIX.

Example classes:
- {{gtClass:GtLHostExamples}}: the host and its services: refusals, rendering, the read-only gate, process identities, detached processes, files
- {{gtClass:GtLAtomicFileExamples}}: atomic writes and lock files on the real disk
- {{gtClass:GtLFileFormatExamples}}: file formats, their versions and durable JSON files
- {{gtClass:GtLCanonicalJsonExamples}}: equal values give one JSON line and one digest

Fakes and support (no examples of their own): {{gtClass:GtLFakeHost}}, {{gtClass:GtLFakeProcesses}} and {{gtClass:GtLFakeHostProcess}} (a host whose effects are faked and recorded), {{gtClass:GtLExampleVanishingFile}} (a file moved away at a chosen call, also used by the journal examples of Gt4Llm-Operations-Examples), {{gtClass:GtLExampleSignallingCommand}}, {{gtClass:GtLExampleLocation}} and {{gtClass:GtLExampleOSPlatform}}. A change to a fake can change the results of the examples of the packages built on this one.
"
Class {
	#name : 'ManifestGt4LlmHostExamples',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Host-Examples-Manifest',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Manifest'
}
