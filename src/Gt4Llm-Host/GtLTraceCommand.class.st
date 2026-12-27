"
I am a command that a step ran, started or spawned.

I keep the command line (quoted as the POSIX shell reads it), its working directory and the names of the variables it sets or removes, never their values ({{gtMethod:GtLTraceCommand class>>#of:mode:}}). A command that ran adds its exit code and the last 2000 characters of its output, a spawned one its process. {{gtMethod:GtLTraceCommand>>#shellLine}} gives a line to run it again by hand, with the variables it set taken from the user's own environment. My Command and Output views show both.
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
	#category : 'Gt4Llm-Host-Trace',
	#package : 'Gt4Llm-Host',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLTraceCommand class >> of: aCommand mode: aSymbol [
	^ self new setCommand: aCommand mode: aSymbol
]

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

{ #category : 'recording' }
GtLTraceCommand >> endedWith: aProcessResult [
	exitCode := aProcessResult exitCode.
	outputTail := self tailOf: aProcessResult output , aProcessResult errorOutput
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

{ #category : 'initialization' }
GtLTraceCommand >> setCommand: aCommand mode: aSymbol [
	commandLine := aCommand commandString.
	workingDirectory := aCommand workingDirectory
			ifNotNil: [ :aDirectory | aDirectory fullName ].
	variableNames := aCommand environment keys asSortedCollection asArray.
	removedVariableNames := aCommand removedVariables asSortedCollection asArray.
	mode := aSymbol
]

{ #category : 'accessing' }
GtLTraceCommand >> shellLine [
	"The command as a line to run by hand, in the dialect of the shell the host's processes service ran it through, whose quoting the recorded command line has (GtLCommand class>>#shell): in its working directory, without the variables it removed, and with those it set by name only, their values taken from the user's environment (values are never recorded)."

	^ self shellLineIn: GtLCommand shell
]

{ #category : 'accessing' }
GtLTraceCommand >> shellLineIn: aShellDialect [
	^ aShellDialect
		handRunLineOf: commandLine
		in: workingDirectory
		removing: self removedVariableNames
		requiring: self variableNames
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
