"
I am a system whose services are not built: I have no capability, so every intent that needs one is refused with its reason.

Nothing falls back to POSIX. My services are the base ones ({{gtClass:GtLProcessService}}, {{gtClass:GtLFileService}}, {{gtClass:GtLInstallationLayout}}), which refuse every effect and every command with the intent they render; my account knows no home, and asking for my shell is refused. What needs no system tool still works: a checksum or the size of a tree read in the image, the case rule. My subclasses are {{gtClass:GtLWindowsHost}} and {{gtClass:GtLUnknownHost}}.
"
Class {
	#name : 'GtLUnbuiltHost',
	#superclass : 'GtLHost',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'capabilities' }
GtLUnbuiltHost >> capabilities [
	^ #()
]

{ #category : 'testing' }
GtLUnbuiltHost >> isCaseSensitive [
	"Nothing is folded where the file system is not known."

	^ true
]

{ #category : 'services' }
GtLUnbuiltHost >> newAccount [
	^ GtLAccountService new
]

{ #category : 'services' }
GtLUnbuiltHost >> newFiles [
	^ GtLFileService new
]

{ #category : 'services' }
GtLUnbuiltHost >> newLayout [
	^ GtLInstallationLayout new
]

{ #category : 'services' }
GtLUnbuiltHost >> newProcesses [
	^ GtLProcessService new
]

{ #category : 'services' }
GtLUnbuiltHost >> newShell [
	^ GtLHostRefusal signal: (self refusalFor: #writeScripts)
]
