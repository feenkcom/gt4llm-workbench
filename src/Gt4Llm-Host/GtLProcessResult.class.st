"
I am the result of a command run to its end: its exit code, its output and its error output.

A host's processes service answers me for a short command ({{gtMethod:GtLProcessService>>#runShort:}}); {{gtMethod:GtLProcessResult>>#isSuccess}} says whether it exited with 0.
"
Class {
	#name : 'GtLProcessResult',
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
GtLProcessResult class >> exitCode: anInteger output: anOutput errorOutput: anErrorOutput [
	^ self new
		setExitCode: anInteger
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
GtLProcessResult >> setExitCode: anInteger output: anOutput errorOutput: anErrorOutput [
	exitCode := anInteger.
	output := anOutput.
	errorOutput := anErrorOutput
]
