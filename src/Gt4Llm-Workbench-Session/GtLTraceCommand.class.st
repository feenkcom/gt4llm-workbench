"
I am a command a step ran, started or spawned: its command line (executable and arguments, quoted when it was recorded), its working directory and the names of the variables it sets or removes, never their values. A command that ran answers its exit code and the tail of its output; a spawned one answers its process. The manager shows me as a line to run again by hand (shellLine).
"
Class {
	#name : 'GtLTraceCommand',
	#superclass : 'GtLTraceEntry',
	#instVars : [
		'commandLine',
		'workingDirectory',
		'variableNames',
		'removedVariableNames',
		'mode',
		'exitCode',
		'outputTail',
		'process'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'accessing' }
GtLTraceCommand >> commandLine [
	^ commandLine
]

{ #category : 'accessing' }
GtLTraceCommand >> description [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: mode;
				space;
				nextPutAll: commandLine.
			exitCode
				ifNotNil: [ aStream
						nextPutAll: ' → exit ';
						print: exitCode ].
			process
				ifNotNil: [ aStream
						nextPutAll: ' → ';
						nextPutAll: process ] ]
]

{ #category : 'converting' }
GtLTraceCommand >> detailDictionary [
	^ OrderedDictionary new
		at: 'mode' put: mode;
		at: 'commandLine' put: commandLine;
		at: 'workingDirectory' put: workingDirectory;
		at: 'variableNames' put: self variableNames;
		at: 'removedVariableNames' put: self removedVariableNames;
		at: 'exitCode' put: exitCode;
		at: 'outputTail' put: outputTail;
		at: 'process' put: process;
		yourself
]

{ #category : 'accessing' }
GtLTraceCommand >> exitCode [
	^ exitCode
]

{ #category : 'accessing' }
GtLTraceCommand >> exitCode: anInteger [
	exitCode := anInteger
]

{ #category : 'views' }
GtLTraceCommand >> gtCommandFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Command';
		priority: 10;
		question: 'Which command line ran, where, and which variables did it set or remove (names only)? A click on a row opens its value.';
		items: [ {'command line' -> commandLine.
				'mode' -> mode.
				'working directory' -> (workingDirectory ifNil: [ 'inherited' ]).
				'variables set' -> self variableNames.
				'variables removed' -> self removedVariableNames.
				'process' -> (process ifNil: [ '' ])} ];
		column: 'Aspect'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | self textOf: each value ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLTraceCommand >> gtOutputFor: aView [
	<gtView>
	exitCode ifNil: [ ^ aView empty ].
	^ aView textEditor
		title: 'Output';
		priority: 20;
		question: 'What did the command print at the end, and with which exit code did it end?';
		text: [ 'exit ' , exitCode printString , String cr , self outputTail ]
]

{ #category : 'accessing' }
GtLTraceCommand >> kindLabel [
	^ 'command'
]

{ #category : 'accessing' }
GtLTraceCommand >> mode [
	^ mode
]

{ #category : 'accessing' }
GtLTraceCommand >> outputTail [
	^ outputTail ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLTraceCommand >> process: aProcessIdentity [
	process := aProcessIdentity printString
]

{ #category : 'accessing' }
GtLTraceCommand >> removedVariableNames [
	^ removedVariableNames ifNil: [ #() ]
]

{ #category : 'converting' }
GtLTraceCommand >> restoreDetailFrom: aDictionary [
	mode := (aDictionary at: 'mode' ifAbsent: [ 'ran' ]) asSymbol.
	commandLine := aDictionary at: 'commandLine' ifAbsent: [ '' ].
	workingDirectory := aDictionary at: 'workingDirectory' ifAbsent: [ nil ].
	variableNames := (aDictionary at: 'variableNames' ifAbsent: [ #() ]) asArray.
	removedVariableNames := (aDictionary
			at: 'removedVariableNames'
			ifAbsent: [ #() ]) asArray.
	exitCode := aDictionary at: 'exitCode' ifAbsent: [ nil ].
	outputTail := aDictionary at: 'outputTail' ifAbsent: [ nil ].
	process := aDictionary at: 'process' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLTraceCommand >> tailOf: aString [
	^ aString size > 2000 ifTrue: [ aString last: 2000 ] ifFalse: [ aString ]
]

{ #category : 'views' }
GtLTraceCommand >> textOf: aValue [
	aValue isString ifTrue: [ ^ aValue ].
	^ ', ' join: aValue
]

{ #category : 'accessing' }
GtLTraceCommand >> variableNames [
	^ variableNames ifNil: [ #() ]
]
