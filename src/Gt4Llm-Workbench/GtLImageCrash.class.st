"
I am the end of an agent image that ended while no operation stopped it, with what it left behind.

The monitor makes me once per image process ({{gtMethod:GtLWorkSessionImageController>>#noteCrashAt:after:}}). I keep the crash reports the image or the VM wrote into the session folder since that image started (`PharoDebug.log`, `crash.dmp`), each with the first line of its last entry, and the last lines of the image's log; my Crash view shows them. When the work session's last operation was interrupted (its workbench image ended or restarted while it ran), my reason names that operation, since it may have stopped the image.

The Stopped row shows my reason until the next start, and the journal keeps it as a crash line. An image that quit by itself is a {{gtClass:GtLImageQuit}}, not a crash.
"
Class {
	#name : 'GtLImageCrash',
	#superclass : 'Object',
	#instVars : [
		'identity',
		'noticedAt',
		'reports',
		'logTail',
		'interruptedLabel'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'reading' }
GtLImageCrash class >> firstLineOf: aFile [
	"PharoDebug.log is appended to: its last entry starts after the last marker line. Only the end of the file is read, as bytes, so a broken byte (a crash may write one) or a cut inside a UTF-8 sequence does not end the read."

	| theBytes theLines anIndex |
	theBytes := aFile
			binaryReadStreamDo: [ :aStream | 
				aStream position: (aFile size - 65536 max: 0).
				aStream upToEnd ].
	theLines := (self lenientlyDecoded: theBytes) lines
			collect: [ :each | each trimBoth ].
	anIndex := theLines findLast: [ :each | each = 'THERE_BE_DRAGONS_HERE' ].
	^ (theLines allButFirst: anIndex)
		detect: [ :each | each notEmpty ]
		ifNone: [ '' ]
]

{ #category : 'reading' }
GtLImageCrash class >> lenientlyDecoded: aByteArray [
	"A read that starts inside a UTF-8 sequence skips its continuation bytes; a file that is not UTF-8 at all is read as Latin-1."

	| aStart |
	aStart := (aByteArray
			findFirst: [ :each | (each between: 16r80 and: 16rBF) not ]) max: 1.
	^ [ (aByteArray copyFrom: aStart to: aByteArray size) utf8Decoded ]
		on: ZnCharacterEncodingError
		do: [ :anError | (ZnCharacterEncoder newForEncoding: 'latin1') decodeBytes: aByteArray ]
]

{ #category : 'reading' }
GtLImageCrash class >> logTailOf: aWorkSession [
	| aLog theLines |
	aLog := aWorkSession directory / 'logs' / 'image.log'.
	aLog exists ifFalse: [ ^ #() ].
	theLines := (aLog contents lines collect: [ :each | each trimBoth ])
			reject: [ :each | each isEmpty ].
	^ (theLines last: (5 min: theLines size)) asArray
]

{ #category : 'instance creation' }
GtLImageCrash class >> of: anIdentity startedAt: aStartTime in: aWorkSession at: aTime [
	^ self new
		setIdentity: anIdentity
		noticedAt: aTime
		reports: (self reportsIn: aWorkSession since: aStartTime)
		logTail: (self logTailOf: aWorkSession)
]

{ #category : 'accessing' }
GtLImageCrash class >> reportFileNames [
	"What the image (PharoDebug.log) and the VM (crash.dmp) write into their working directory, the session folder, when they fail."

	^ #('PharoDebug.log' 'crash.dmp')
]

{ #category : 'reading' }
GtLImageCrash class >> reportsIn: aWorkSession since: aStartTime [
	"Only reports written since the image started: an older one is about another run."

	^ ((self reportFileNames collect: [ :each | aWorkSession directory / each ])
		select: [ :each | 
			each exists
				and: [ aStartTime isNil or: [ each modificationTime >= aStartTime ] ] ])
		collect: [ :each | each basename -> (self firstLineOf: each) ]
]

{ #category : 'converting' }
GtLImageCrash >> asJournalDictionary [
	^ OrderedDictionary new
		at: 'summary' put: self reason;
		at: 'image' put: identity printString;
		at: 'reports' put: (reports collect: [ :each | each key ]) asArray;
		at: 'logTail' put: logTail;
		yourself
]

{ #category : 'views' }
GtLImageCrash >> gtCrashFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Crash';
		priority: 10;
		question: 'Why did the image end while no operation stopped it, and what did it leave?';
		items: [ {'Image process' -> identity printString.
				'Noticed at' -> noticedAt printString.
				'Reason' -> self reason}
				, (reports collect: [ :each | each key -> each value ])
				, (logTail collect: [ :each | 'logs/image.log' -> each ]) ];
		column: 'What'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'accessing' }
GtLImageCrash >> identity [
	^ identity
]

{ #category : 'initialization' }
GtLImageCrash >> interruptedLabel: aString [
	interruptedLabel := aString
]

{ #category : 'testing' }
GtLImageCrash >> isCrash [
	^ true
]

{ #category : 'testing' }
GtLImageCrash >> isOf: anIdentity [
	^ anIdentity notNil
		and: [ identity notNil and: [ identity isSameProcessAs: anIdentity ] ]
]

{ #category : 'accessing' }
GtLImageCrash >> journalEvent [
	^ 'crash'
]

{ #category : 'accessing' }
GtLImageCrash >> logTail [
	^ logTail
]

{ #category : 'accessing' }
GtLImageCrash >> noticedAt [
	^ noticedAt
]

{ #category : 'printing' }
GtLImageCrash >> printOn: aStream [
	aStream
		nextPutAll: 'crash of ';
		print: identity;
		nextPutAll: ': ';
		nextPutAll: self reason
]

{ #category : 'accessing' }
GtLImageCrash >> reason [
	"Why my image ended, as far as the monitor knows: no operation stopped it, or an operation that may have stopped it was interrupted (its workbench image ended or restarted while it ran)."

	| aWhy |
	aWhy := interruptedLabel
			ifNil: [ 'the image ended while no operation stopped it' ]
			ifNotNil: [ 'the image ended after ' , interruptedLabel , ' was interrupted' ].
	^ reports
		ifEmpty: [ aWhy , ', and left no crash report' ]
		ifNotEmpty: [ aWhy , ': ' , reports first value , ' (' , reports first key , ')' ]
]

{ #category : 'accessing' }
GtLImageCrash >> reports [
	^ reports
]

{ #category : 'initialization' }
GtLImageCrash >> setIdentity: anIdentity noticedAt: aTime reports: theReports logTail: theLines [
	identity := anIdentity.
	noticedAt := aTime.
	reports := theReports.
	logTail := theLines
]
