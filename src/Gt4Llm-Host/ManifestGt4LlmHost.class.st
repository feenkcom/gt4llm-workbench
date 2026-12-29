"
The operating system as objects, for the packages of the Agent Workbench: its OS layer.

An OS layer is for code that must run the same on every system, show what it will do before it does it, and run on a fake system in examples. A {{gtClass:GtLHost}} answers intents through its services: processes, files, shell, installation layout, account and ports. What a coding agent or the workbench's UI expects of a system (trust keys, the terminal to open) is not here. The package also has the files the layers above share: atomic writes ({{gtClass:GtLAtomicFile}}), JSON text that is the same for equal values ({{gtClass:GtLCanonicalJson}}), versioned JSON files ({{gtClass:GtLFileFormat}}, {{gtClass:GtLJsonFile}}) and locks that name their owner ({{gtClass:GtLLockFile}}). The examples are in `Gt4Llm-Host-Examples`.
"
Class {
	#name : 'ManifestGt4LlmHost',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Host-Manifest',
	#package : 'Gt4Llm-Host',
	#tag : 'Manifest'
}
