"
I am one file of a configuration refresh: its path in the agent folder, what it holds, what the configuration writes now, and the digest the manifest recorded when the workbench wrote it. From these I tell whether it is current, stale, missing, edited by the user, or the user's own.
"
Class {
	#name : 'GtLAgentFileRefresh',
	#superclass : 'Object',
	#instVars : [
		'path',
		'current',
		'desired',
		'ownedDigest',
		'row'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFileRefresh class >> path: aPath current: aCurrentString desired: aDesiredString ownedDigest: aDigest [
	^ self new
		setPath: aPath
		current: aCurrentString
		desired: aDesiredString
		ownedDigest: aDigest
]

{ #category : 'instance creation' }
GtLAgentFileRefresh class >> row: aRow in: anAgentFolder [
	"One file row of the manager's plan, with what the folder holds and what the record owns, for the diff."

	| aFile |
	aFile := anAgentFolder directory resolveString: aRow path.
	^ (self
		path: aRow path
		current: (aFile exists ifTrue: [ aFile contents ] ifFalse: [ nil ])
		desired: (aRow contribution
				ifNotNil: [ :aContribution | aContribution contents withUnixLineEndings ])
		ownedDigest: (anAgentFolder configuration ownedFiles
				at: aRow path
				ifAbsent: [ nil ]))
		setRow: aRow;
		yourself
]

{ #category : 'accessing' }
GtLAgentFileRefresh >> current [
	^ current
]

{ #category : 'accessing' }
GtLAgentFileRefresh >> desired [
	^ desired
]

{ #category : 'accessing' }
GtLAgentFileRefresh >> diffSummary [
	"The first changed lines, short enough for a plan line."

	| theLines |
	theLines := self diffText lines.
	^ ' | '
		join: ((theLines first: (2 min: theLines size))
				collect: [ :each | each truncateTo: 60 ])
]

{ #category : 'accessing' }
GtLAgentFileRefresh >> diffText [
	"The lines the refresh removes (-) and adds (+)."

	| theOld theNew |
	theOld := (current ifNil: [ '' ]) lines.
	theNew := (desired ifNil: [ '' ]) lines.
	^ String lf
		join: ((theOld reject: [ :each | theNew includes: each ])
				collect: [ :each | '- ' , each ])
				, ((theNew reject: [ :each | theOld includes: each ])
						collect: [ :each | '+ ' , each ])
]

{ #category : 'testing' }
GtLAgentFileRefresh >> needsWriting [
	"As the plan's row decides."

	^ row changesTheFolder
]

{ #category : 'accessing' }
GtLAgentFileRefresh >> path [
	^ path
]

{ #category : 'printing' }
GtLAgentFileRefresh >> printOn: aStream [
	aStream
		nextPutAll: path;
		nextPutAll: ' (';
		nextPutAll: self state;
		nextPut: $)
]

{ #category : 'accessing' }
GtLAgentFileRefresh >> row [
	^ row
]

{ #category : 'initialization' }
GtLAgentFileRefresh >> setPath: aPath current: aCurrentString desired: aDesiredString ownedDigest: aDigest [
	path := aPath.
	current := aCurrentString.
	desired := aDesiredString.
	ownedDigest := aDigest
]

{ #category : 'initialization' }
GtLAgentFileRefresh >> setRow: aRow [
	row := aRow
]

{ #category : 'testing' }
GtLAgentFileRefresh >> state [
	desired ifNil: [ ^ #noLongerWritten ].
	current ifNil: [ ^ #missing ].
	ownedDigest ifNil: [ ^ #usersOwn ].
	ownedDigest = 'merged' ifTrue: [ ^ #merged ].
	(GtLAtomicFile digestOf: current) = ownedDigest ifFalse: [ ^ #editedByTheUser ].
	current = desired ifTrue: [ ^ #current ].
	^ #stale
]
