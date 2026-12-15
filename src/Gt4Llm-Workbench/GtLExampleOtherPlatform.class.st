"
I am a client-shaped second platform for examples, as a client's Windows platform would be: another shell (GtLExampleOtherShell), a terminal that is not Terminal.app (GtLExampleOtherTerminalApplication), Claude trust keys with forward slashes and a private folder of my own. A client gives its platform to the manager through the workbench's environment, and to a session image through GtLPlatform class>>current:. I answer one process id and count how often I am asked, so examples show that the workbench asks me for every pid of the current process and writes no POSIX script.
"
Class {
	#name : 'GtLExampleOtherPlatform',
	#superclass : 'GtLPlatform',
	#instVars : [
		'pidQuestions'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'constants' }
GtLExampleOtherPlatform class >> processId [
	^ 70001
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> claudeTrustKeyFor: aDirectory [
	"Claude writes the keys of a Windows folder with forward slashes."

	^ aDirectory fullName copyReplaceAll: '\' with: '/'
]

{ #category : 'processes' }
GtLExampleOtherPlatform >> currentProcessId [
	pidQuestions := self pidQuestions + 1.
	^ self class processId
]

{ #category : 'startup script' }
GtLExampleOtherPlatform >> currentProcessIdSource [
	^ self class processId printString
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> defaultTerminalApplication [
	^ GtLExampleOtherTerminalApplication new
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> installerTarget [
	^ 'x86_64-pc-windows-msvc'
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> pidQuestions [
	"How often the workbench asked me for the id of the current process."

	^ pidQuestions ifNil: [ 0 ]
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> privateDirectoryName [
	^ 'gtl-workbench-other'
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> releasePlatformName [
	^ 'Windows-x86_64'
]

{ #category : 'accessing' }
GtLExampleOtherPlatform >> shell [
	^ GtLExampleOtherShell new
]

{ #category : 'processes' }
GtLExampleOtherPlatform >> startTimeOfProcess: aPid [
	^ 'started on the other platform'
]
