"
I am the result of a command run to its end: its exit code, its output and its error output.

A host's processes service answers me for a short command ({{gtMethod:GtLProcessService>>#runShort:}}); {{gtMethod:GtLCommandResult>>#isSuccess}} says whether it exited with 0.
"
Class {
	#name : 'GtLCommandResult',
	#superclass : 'Object',
	#instVars : [
		'exitCode',
		'output',
		'errorOutput'
	],
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
}

{ #category : 'instance creation' }
GtLCommandResult class >> exitCode: anInteger output: anOutput errorOutput: anErrorOutput [
	^ self new
		setExitCode: anInteger
		output: anOutput
		errorOutput: anErrorOutput
]

{ #category : 'accessing' }
GtLCommandResult >> errorOutput [
	^ errorOutput ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLCommandResult >> exitCode [
	^ exitCode
]

{ #category : 'testing' }
GtLCommandResult >> isSuccess [
	^ exitCode = 0
]

{ #category : 'accessing' }
GtLCommandResult >> output [
	^ output ifNil: [ '' ]
]

{ #category : 'initialization' }
GtLCommandResult >> setExitCode: anInteger output: anOutput errorOutput: anErrorOutput [
	exitCode := anInteger.
	output := anOutput.
	errorOutput := anErrorOutput
]
