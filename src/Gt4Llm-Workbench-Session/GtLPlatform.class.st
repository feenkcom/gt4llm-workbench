"
I am the operating system as the workbench needs it: process ids and start times, the expression a startup script evaluates for its pid, and in the manager package the shell, the default terminal, the account's home, the names of GT's downloads and Claude's trust key of a folder. The manager takes its platform from its environment (GtLWorkbenchEnvironment>>platform: or the subclass that runsOn: the system); a session image takes current, which a client may set (current:). Examples give the environment another one (GtLExampleOtherPlatform).
"
Class {
	#name : 'GtLPlatform',
	#superclass : 'Object',
	#classVars : [
		'Current'
	],
	#category : 'Gt4Llm-Workbench-Session-Platform',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Platform'
}

{ #category : 'accessing' }
GtLPlatform class >> current [
	"The platform of this VM: the one a client set (current:), else the platform that runs on OSPlatform current; POSIX for Unix and macOS, and so far elsewhere too."

	^ Current ifNil: [ self forOSPlatform: OSPlatform current ]
]

{ #category : 'accessing' }
GtLPlatform class >> current: aPlatformOrNil [
	"A client's platform (a Windows one, say) for the workbench in this image: the manager's environment and the startup run of a session image take it; nil goes back to the one of the VM."

	Current := aPlatformOrNil
]

{ #category : 'accessing' }
GtLPlatform class >> forOSPlatform: anOSPlatform [
	^ (self allSubclasses
		detect: [ :each | each runsOn: anOSPlatform ]
		ifNone: [ GtLPosixPlatform ]) new
]

{ #category : 'testing' }
GtLPlatform class >> runsOn: anOSPlatform [
	^ false
]

{ #category : 'processes' }
GtLPlatform >> currentProcessId [
	^ self subclassResponsibility
]

{ #category : 'startup script' }
GtLPlatform >> currentProcessIdSource [
	"The expression a startup script evaluates in a session image for its pid, before any workbench code is loaded there."

	^ self subclassResponsibility
]

{ #category : 'processes' }
GtLPlatform >> startTimeOfProcess: aPid [
	"The start time of the process as the platform tells it, or nil: with the pid it tells a process from a later one with the same pid."

	^ self subclassResponsibility
]
