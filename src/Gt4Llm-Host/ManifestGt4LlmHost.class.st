"
The operating system as objects, for the packages of the Agent Workbench.

A {{gtClass:GtLHost}} offers its services (processes, files, shells), so that the code above runs on a real host or on a fake one. The package also has the durable files the layers above share: atomic writes ({{gtClass:GtLAtomicFile}}), versioned JSON files ({{gtClass:GtLJsonFile}}) and locks that name their owner ({{gtClass:GtLOwnedLock}}). The examples are in `Gt4Llm-Host-Examples`.
"
Class {
	#name : 'ManifestGt4LlmHost',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Host-Manifest',
	#package : 'Gt4Llm-Host',
	#tag : 'Manifest'
}
