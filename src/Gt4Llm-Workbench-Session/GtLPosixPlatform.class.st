"
I am macOS and Linux: process ids from LibC, start times from ps, scripts and hooks for /bin/sh (GtLPosixShell), the home from the user database and Claude's trust keys as full paths. I name GT's downloads for my system and architecture and open Terminal.app on macOS only; the examples pin both (system:architecture:), so that they name the same files on every system.
"
Class {
	#name : 'GtLPosixPlatform',
	#superclass : 'GtLPlatform',
	#instVars : [
		'systemName',
		'architecture'
	],
	#category : 'Gt4Llm-Workbench-Session-Platform',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Platform'
}

{ #category : 'testing' }
GtLPosixPlatform class >> runsOn: anOSPlatform [
	^ anOSPlatform isUnix or: [ anOSPlatform isMacOS ]
]

{ #category : 'processes' }
GtLPosixPlatform >> currentProcessId [
	^ LibC uniqueInstance getpid
]

{ #category : 'startup script' }
GtLPosixPlatform >> currentProcessIdSource [
	^ 'LibC uniqueInstance getpid'
]

{ #category : 'processes' }
GtLPosixPlatform >> startTimeOfProcess: aPid [
	"ps ends at once, so the blocking call does not freeze the VM for long."

	| anOutput |
	anOutput := (GtExternalProcessBuilder new
			command: '/bin/ps';
			args: {'-o'.
					'lstart='.
					'-p'.
					aPid printString};
			yourself) output.
	^ anOutput stdout trimBoth ifEmpty: [ nil ]
]
