"
I am macOS as a host.

My file system is case-insensitive by default, so resource keys are folded ({{gtMethod:GtLHost>>#canonicalKeyOf:}}). My services: {{gtClass:GtLPosixProcesses}} (ps and lsof), {{gtClass:GtLPosixFiles}} (ditto, clones with cp -c on APFS, curl), {{gtClass:GtLMacLayout}} (GT inside GlamorousToolkit.app) and the account's home read at the macOS place in the user database.
"
Class {
	#name : 'GtLMacHost',
	#superclass : 'GtLPosixHost',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'testing' }
GtLMacHost class >> runsOn: anOSPlatform [
	^ anOSPlatform isMacOS
]

{ #category : 'accessing' }
GtLMacHost class >> systemName [
	^ 'MacOS'
]

{ #category : 'testing' }
GtLMacHost >> isCaseSensitive [
	^ false
]

{ #category : 'services' }
GtLMacHost >> newAccount [
	^ GtLAccountService new passwordHomeOffset: 48
]

{ #category : 'services' }
GtLMacHost >> newFiles [
	^ GtLPosixFiles new
]

{ #category : 'services' }
GtLMacHost >> newLayout [
	^ GtLMacLayout new
]

{ #category : 'services' }
GtLMacHost >> newProcesses [
	^ GtLPosixProcesses new
]
