"
I am a processes service for examples that runs the real composition of its commands and fakes only the commands at the bottom with canned answers.

Unlike {{gtClass:GtLFakeWorkbenchProcesses}}, which plays whole commands, I keep what {{gtClass:GtLPosixProcesses}} does around a command (a detached spawn runs a shell wrapper, then asks ps for the start time) and answer only its {{gtMethod:GtLCannedProcesses>>#basicRun:}}, with a pid from the shell and a time from ps ({{gtMethod:GtLCannedProcesses>>#cannedOutputOf:}}); {{gtMethod:GtLCannedProcesses>>#commands}} records what ran. So an example sees what a trace records when the real composition runs. Used by {{gtMethod:GtLWorkbenchTraceExamples>>#aDetachedSpawnRecordsOneCommandWithoutVariableValues}}; {{gtClass:GtLListingProcesses}} subclasses me.
"
Class {
	#name : 'GtLCannedProcesses',
	#superclass : 'GtLPosixProcesses',
	#instVars : [
		'commands'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'running' }
GtLCannedProcesses >> basicRun: aCommand [
	self commands add: aCommand.
	^ GtLCommandResult
		exitCode: 0
		output: (self cannedOutputOf: aCommand)
		errorOutput: ''
]

{ #category : 'running' }
GtLCannedProcesses >> cannedOutputOf: aCommand [
	aCommand executable = '/bin/sh' ifTrue: [ ^ '4242' ].
	aCommand executable = self psExecutable
		ifTrue: [ ^ 'Thu Dec  3 01:00:00 2026' ].
	^ ''
]

{ #category : 'accessing' }
GtLCannedProcesses >> commands [
	^ commands ifNil: [ commands := OrderedCollection new ]
]

{ #category : 'private' }
GtLCannedProcesses >> nativeCommandOf: aCommand [
	^ nil
]

{ #category : 'private' }
GtLCannedProcesses >> runNative: aNativeCommand of: aCommand [
	^ self basicRun: aCommand
]
