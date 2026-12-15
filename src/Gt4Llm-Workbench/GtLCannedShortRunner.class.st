"
I am a process runner for examples that keeps the real composition of its commands (a detached spawn runs a shell wrapper, then asks ps for the start time) and fakes only the leaf runShort: with canned answers. I show what a trace records when the real composition runs.
"
Class {
	#name : 'GtLCannedShortRunner',
	#superclass : 'GtLProcessRunner',
	#instVars : [
		'commands'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'running' }
GtLCannedShortRunner >> cannedOutputOf: aCommand [
	aCommand executable = '/bin/sh' ifTrue: [ ^ '4242' ].
	aCommand executable = '/bin/ps' ifTrue: [ ^ 'Thu Dec  3 01:00:00 2026' ].
	^ ''
]

{ #category : 'accessing' }
GtLCannedShortRunner >> commands [
	^ commands ifNil: [ commands := OrderedCollection new ]
]

{ #category : 'running' }
GtLCannedShortRunner >> runShort: aCommand [
	self commands add: aCommand.
	^ GtLProcessResult
		command: aCommand
		exitCode: 0
		output: (self cannedOutputOf: aCommand)
		errorOutput: ''
]
