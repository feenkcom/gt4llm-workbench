"
I am pulse.json, the sign of life an agent image's watchdog writes into its session folder.

The {{gtClass:GtLImageWatchdog}} writes me every period from a process just below the timer's priority: when I was written, the VM session, when a process last ran at each watched priority, the process that keeps them from running when some starve, and what failed in the watchdog since the last pulse. The workbench image reads me ({{gtMethod:GtLImagePulse class>>#readFromDirectory:}}) to tell a running image from one that does not respond, and for how long. My file is lenient ({{gtMethod:GtLImagePulse class>>#jsonFormat}}): a pulse of a newer format is still read.

{{gtMethod:GtLImagePulse>>#problemAt:after:}} says it: an old pulse means the VM runs no Smalltalk at all (stopped, blocked in a call, or busy at the timer's priority); a fresh pulse with an old priority level means the image is alive but starved, and names the busy process.
"
Class {
	#name : 'GtLImagePulse',
	#superclass : 'Object',
	#instVars : [
		'writtenAt',
		'vmSessionId',
		'levels',
		'busyProcess',
		'writeProblem'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLImagePulse class >> fileName [
	^ 'pulse.json'
]

{ #category : 'accessing' }
GtLImagePulse class >> jsonFormat [
	"Written every period by the image's watchdog, read by the workbench image."

	<gtLJsonFormat: #lenient>
	^ GtLFileFormat named: self fileName version: 1
]

{ #category : 'instance creation' }
GtLImagePulse class >> readFromDirectory: aSessionDirectory [
	| aFile |
	aFile := aSessionDirectory / self fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ self new readFrom: (self jsonFormat readFile: aFile) dictionary
]

{ #category : 'printing' }
GtLImagePulse class >> textOf: aDuration [
	| theSeconds |
	theSeconds := aDuration asSeconds.
	theSeconds < 120 ifTrue: [ ^ theSeconds printString , ' s' ].
	theSeconds < 7200 ifTrue: [ ^ (theSeconds // 60) printString , ' min' ].
	^ (theSeconds // 3600) printString , ' h'
]

{ #category : 'instance creation' }
GtLImagePulse class >> vmSessionId: aString writtenAt: aDateAndTime levels: aDictionary [
	^ self new
		setVmSessionId: aString
		writtenAt: aDateAndTime
		levels: aDictionary
]

{ #category : 'converting' }
GtLImagePulse >> asDictionary [
	| theLevels |
	theLevels := OrderedDictionary new.
	self levels
		keysAndValuesDo: [ :aPriority :aTime | theLevels at: aPriority printString put: aTime printString ].
	^ OrderedDictionary new
		at: 'writtenAt' put: writtenAt printString;
		at: 'vmSessionId' put: vmSessionId;
		at: 'levels' put: theLevels;
		at: 'busyProcess' put: busyProcess;
		at: 'writeProblem' put: writeProblem;
		yourself
]

{ #category : 'accessing' }
GtLImagePulse >> busyProcess [
	^ busyProcess
]

{ #category : 'accessing' }
GtLImagePulse >> busyProcess: aDictionary [
	busyProcess := aDictionary
]

{ #category : 'views' }
GtLImagePulse >> busyProcessRows [
	busyProcess ifNil: [ ^ #() ].
	^ {'busy process'
			-> ((busyProcess at: 'name' ifAbsent: [ '?' ]) asString , ' at priority '
					, (busyProcess at: 'priority' ifAbsent: [ '?' ]) printString)}
		, ((busyProcess at: 'frames' ifAbsent: [ #() ])
				collect: [ :each | 'frame' -> each ])
]

{ #category : 'printing' }
GtLImagePulse >> busyProcessText [
	busyProcess ifNil: [ ^ '' ].
	^ '; busy: ' , (busyProcess at: 'name' ifAbsent: [ 'a process' ]) asString
		, ' at priority ' , (busyProcess at: 'priority' ifAbsent: [ '?' ]) printString
]

{ #category : 'views' }
GtLImagePulse >> gtLevelsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Levels';
		priority: 10;
		question: 'When did the image''s processes at each watched priority last run, which process kept them busy, and did the watchdog fail since its last pulse?';
		items: [ self levelRows , {'pulse written' -> writtenAt printString}
				, self busyProcessRows
				, (writeProblem
						ifNil: [ #() ]
						ifNotNil: [ :aProblem | {'failed since the last pulse' -> aProblem} ]) ];
		column: 'Priority / fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLImagePulse >> isSilentAt: aTime after: aDuration [
	^ aTime - writtenAt > aDuration
]

{ #category : 'views' }
GtLImagePulse >> levelRows [
	^ self levels associations
		collect: [ :each | 
			('priority ' , each key printString)
				-> (each value printString , ' (' , (self class textOf: writtenAt - each value)
						, ' before the pulse)') ]
]

{ #category : 'accessing' }
GtLImagePulse >> levels [
	^ levels ifNil: [ levels := OrderedDictionary new ]
]

{ #category : 'printing' }
GtLImagePulse >> printOn: aStream [
	aStream
		nextPutAll: 'pulse of ';
		nextPutAll: vmSessionId asString;
		nextPutAll: ' at ';
		print: writtenAt
]

{ #category : 'querying' }
GtLImagePulse >> problemAt: aTime after: aDuration [
	"Why the image does not respond at aTime, or nil when its pulse is fresh and every watched priority ran within aDuration."

	| theStarved |
	(self isSilentAt: aTime after: aDuration)
		ifTrue: [ ^ (self silenceTextAt: aTime)
				, ': the VM runs no Smalltalk (stopped, blocked in a call, or busy at the timer''s priority)' ].
	theStarved := self starvedLevelsAt: aTime after: aDuration.
	theStarved ifEmpty: [ ^ nil ].
	^ 'not responding for '
		, (self class textOf: aTime - (self levels at: theStarved max))
		, ': its processes at priority ' , theStarved max printString
		, ' and below have not run' , self busyProcessText
]

{ #category : 'reading' }
GtLImagePulse >> readFrom: aDictionary [
	writtenAt := DateAndTime fromString: (aDictionary at: 'writtenAt').
	vmSessionId := aDictionary at: 'vmSessionId' ifAbsent: [ nil ].
	levels := OrderedDictionary new.
	(aDictionary at: 'levels' ifAbsent: [ Dictionary new ])
		keysAndValuesDo: [ :aPriority :aTime | levels at: aPriority asInteger put: (DateAndTime fromString: aTime) ].
	busyProcess := aDictionary at: 'busyProcess' ifAbsent: [ nil ].
	writeProblem := aDictionary at: 'writeProblem' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
GtLImagePulse >> setVmSessionId: aString writtenAt: aDateAndTime levels: aDictionary [
	vmSessionId := aString.
	writtenAt := aDateAndTime.
	levels := aDictionary
]

{ #category : 'printing' }
GtLImagePulse >> silenceTextAt: aTime [
	^ 'no pulse for ' , (self class textOf: aTime - writtenAt)
]

{ #category : 'querying' }
GtLImagePulse >> starvedLevelsAt: aTime after: aDuration [
	"The watched priorities whose processes have not run for longer than aDuration: a process at a higher priority keeps them from running."

	^ (self levels associations select: [ :each | aTime - each value > aDuration ])
		collect: [ :each | each key ]
]

{ #category : 'accessing' }
GtLImagePulse >> vmSessionId [
	^ vmSessionId
]

{ #category : 'accessing' }
GtLImagePulse >> writeProblem [
	^ writeProblem
]

{ #category : 'accessing' }
GtLImagePulse >> writeProblem: aString [
	writeProblem := aString
]

{ #category : 'writing' }
GtLImagePulse >> writeToDirectory: aSessionDirectory [
	self class jsonFormat
		write: self asDictionary
		toFile: aSessionDirectory / self class fileName
]

{ #category : 'accessing' }
GtLImagePulse >> writtenAt [
	^ writtenAt
]
