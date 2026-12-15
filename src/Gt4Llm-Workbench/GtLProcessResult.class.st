"
I am the result of a short command run to its end: the command, its exit code, its output and its error output.
"
Class {
	#name : 'GtLProcessResult',
	#superclass : 'Object',
	#instVars : [
		'command',
		'exitCode',
		'output',
		'errorOutput'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLProcessResult class >> command: aCommand exitCode: anInteger output: anOutput errorOutput: anErrorOutput [
	^ self new
		setCommand: aCommand
		exitCode: anInteger
		output: anOutput
		errorOutput: anErrorOutput
]

{ #category : 'accessing' }
GtLProcessResult >> errorOutput [
	^ errorOutput ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLProcessResult >> exitCode [
	^ exitCode
]

{ #category : 'testing' }
GtLProcessResult >> isSuccess [
	^ exitCode = 0
]

{ #category : 'accessing' }
GtLProcessResult >> output [
	^ output ifNil: [ '' ]
]

{ #category : 'initialization' }
GtLProcessResult >> setCommand: aCommand exitCode: anInteger output: anOutput errorOutput: anErrorOutput [
	command := aCommand.
	exitCode := anInteger.
	output := anOutput.
	errorOutput := anErrorOutput
]
