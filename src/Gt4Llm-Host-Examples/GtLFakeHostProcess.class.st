"
I am one process of a fake host, scripted by an example.

I have a pid, a start time and a name, and what a process listing shows of me: the program, the argument line, the open files, the working directory, the parent and the process group. I remember each signal I get ({{gtMethod:GtLFakeHostProcess>>#signals}}). A KILL ends me at once; after a TERM I end once a number of liveness polls passed ({{gtMethod:GtLFakeHostProcess>>#pollsAfterTerm:}}, none by default, nil to ignore TERM), so an example decides how long a stop takes.

For the rarer cases: as the wrapper of a long command I write the exit code 143 into its exit file when I get TERM ({{gtMethod:GtLFakeHostProcess>>#exitCodeFile:}}), and a read of whether I live can fail, as a ps that cannot run ({{gtMethod:GtLFakeHostProcess>>#failLivenessReads:}}); I count those reads ({{gtMethod:GtLFakeHostProcess>>#livenessReads}}).

{{gtClass:GtLFakeProcesses}} makes and lists me.
"
Class {
	#name : 'GtLFakeHostProcess',
	#superclass : 'Object',
	#instVars : [
		'pid',
		'name',
		'startTime',
		'alive',
		'pollsAfterTerm',
		'signals',
		'arguments',
		'openFiles',
		'workingDirectory',
		'parentPid',
		'executable',
		'processGroup',
		'exitCodeFile',
		'failingLivenessReads',
		'livenessReads'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeHostProcess class >> pid: anInteger name: aString startTime: aTime [
	^ self new setPid: anInteger name: aString startTime: aTime
]

{ #category : 'accessing' }
GtLFakeHostProcess >> arguments [
	^ arguments ifNil: [ name ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> arguments: aString [
	arguments := aString
]

{ #category : 'converting' }
GtLFakeHostProcess >> asProcessIdentity [
	^ GtLProcessIdentity pid: pid startTime: startTime
]

{ #category : 'converting' }
GtLFakeHostProcess >> asRecord [
	^ OrderedDictionary new
		at: 'pid' put: pid;
		at: 'name' put: name;
		at: 'startTime' put: startTime;
		yourself
]

{ #category : 'accessing' }
GtLFakeHostProcess >> executable [
	^ executable ifNil: [ name ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> executable: aPathString [
	executable := aPathString
]

{ #category : 'accessing' }
GtLFakeHostProcess >> exitCodeFile: aFile [
	"The exit file of the long command I stand for: I write 143 into it when I get TERM, as the shell of a long command does once its command was stopped."

	exitCodeFile := aFile
]

{ #category : 'scripting' }
GtLFakeHostProcess >> failLivenessReads: anInteger [
	"The next anInteger reads of whether I live fail, as a ps that cannot run."

	failingLivenessReads := anInteger
]

{ #category : 'testing' }
GtLFakeHostProcess >> failsLivenessReads [
	^ failingLivenessReads notNil and: [ failingLivenessReads > 0 ]
]

{ #category : 'testing' }
GtLFakeHostProcess >> gotTerm [
	^ signals includes: 'TERM'
]

{ #category : 'testing' }
GtLFakeHostProcess >> isAlive [
	livenessReads := self livenessReads + 1.
	(failingLivenessReads notNil and: [ failingLivenessReads > 0 ])
		ifTrue: [ failingLivenessReads := failingLivenessReads - 1.
			^ self error: 'ps could not tell whether pid ' , pid printString , ' lives' ].
	alive ifFalse: [ ^ false ].
	(self gotTerm and: [ pollsAfterTerm notNil ])
		ifTrue: [ pollsAfterTerm <= 0
				ifTrue: [ alive := false.
					^ false ].
			pollsAfterTerm := pollsAfterTerm - 1 ].
	^ alive
]

{ #category : 'testing' }
GtLFakeHostProcess >> isRunning [
	"Alive, without counting a liveness poll."

	^ alive and: [ (self gotTerm and: [ pollsAfterTerm notNil and: [ pollsAfterTerm <= 0 ] ]) not ]
]

{ #category : 'signalling' }
GtLFakeHostProcess >> kill [
	signals add: 'KILL'.
	alive := false
]

{ #category : 'testing' }
GtLFakeHostProcess >> livenessReads [
	"How often I was asked whether I live, failed reads included."

	^ livenessReads ifNil: [ 0 ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> name [
	^ name
]

{ #category : 'accessing' }
GtLFakeHostProcess >> openFiles [
	^ openFiles ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> openFiles: theFiles [
	openFiles := theFiles
]

{ #category : 'accessing' }
GtLFakeHostProcess >> parentPid [
	^ parentPid ifNil: [ 1 ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> parentPid: anInteger [
	parentPid := anInteger
]

{ #category : 'accessing' }
GtLFakeHostProcess >> pid [
	^ pid
]

{ #category : 'accessing' }
GtLFakeHostProcess >> pollsAfterTerm: anIntegerOrNil [
	pollsAfterTerm := anIntegerOrNil
]

{ #category : 'printing' }
GtLFakeHostProcess >> printOn: aStream [
	aStream
		nextPutAll: 'pid ';
		print: pid;
		space;
		nextPutAll: name
]

{ #category : 'accessing' }
GtLFakeHostProcess >> processGroup [
	"The id of my process group: my own pid unless I was put into another one (processGroup:), as a child of a long command's wrapper is in its group."

	^ processGroup ifNil: [ pid ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> processGroup: anInteger [
	processGroup := anInteger
]

{ #category : 'initialization' }
GtLFakeHostProcess >> setPid: anInteger name: aString startTime: aTime [
	pid := anInteger.
	name := aString.
	startTime := aTime.
	alive := true.
	pollsAfterTerm := 0.
	signals := OrderedCollection new
]

{ #category : 'signalling' }
GtLFakeHostProcess >> signal: aName [
	aName = 'KILL' ifTrue: [ ^ self kill ].
	signals add: aName.
	(aName = 'TERM' and: [ exitCodeFile notNil ])
		ifTrue: [ exitCodeFile
				ensureDelete;
				writeStreamDo: [ :aStream | aStream print: 143 ] ]
]

{ #category : 'accessing' }
GtLFakeHostProcess >> signals [
	^ signals
]

{ #category : 'accessing' }
GtLFakeHostProcess >> startTime [
	^ startTime
]

{ #category : 'accessing' }
GtLFakeHostProcess >> workingDirectory [
	^ workingDirectory
]

{ #category : 'accessing' }
GtLFakeHostProcess >> workingDirectory: aPathString [
	workingDirectory := aPathString
]
