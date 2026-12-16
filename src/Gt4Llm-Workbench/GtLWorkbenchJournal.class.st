"
I am the workbench's own journal: journal.jsonl in its root, one JSON line per event of the workbench itself, such as a deleted work session, whose own journal went with its folder. Only the lease holder writes, through a GtLJsonLinesFile. A line I cannot read, or cannot write, is a problem I keep and the workbench's Journal view shows, as a work session's journal does; a failed write never fails the operation that journals.
"
Class {
	#name : 'GtLWorkbenchJournal',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'readProblems',
		'writeProblems'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchJournal class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'writing' }
GtLWorkbenchJournal >> append: aDictionary [
	"A line that cannot be written is a problem, and does not fail the operation that wrote it: a delete has already moved the folder."

	| aLine |
	workbench mayWrite ifFalse: [ ^ self ].
	aLine := OrderedDictionary new.
	aLine
		at: 'time' put: workbench environment now printString;
		at: 'writer' put: workbench environment vmSessionId.
	aDictionary keysAndValuesDo: [ :aKey :aValue | aLine at: aKey put: aValue ].
	[ self file parent ensureCreateDirectory.
	(GtLJsonLinesFile on: self file) appendAll: {aLine} ]
		on: Error
		do: [ :anError | 
			writeProblems
				add: 'journal not writable: ' , anError messageText asString , ' (lost: '
						, (aLine at: 'event' ifAbsent: [ '?' ]) asString , ')' ]
]

{ #category : 'accessing' }
GtLWorkbenchJournal >> file [
	^ workbench layout journalFile
]

{ #category : 'views' }
GtLWorkbenchJournal >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 20;
		question: 'Which lines of the workbench''s journal could not be read (a torn last line), and which could not be written?';
		items: [ self readLines.
			self problems ]
]

{ #category : 'printing' }
GtLWorkbenchJournal >> printOn: aStream [
	aStream
		nextPutAll: 'Workbench journal ';
		print: self file fullName
]

{ #category : 'accessing' }
GtLWorkbenchJournal >> problems [
	"Of the last read and of every failed write since the manager started."

	^ readProblems , writeProblems asArray
]

{ #category : 'reading' }
GtLWorkbenchJournal >> readLines [
	"A line that does not parse, such as a torn last line, is a problem, not a line; so is a file that cannot be read."

	| theLines theProblems |
	theLines := OrderedCollection new.
	theProblems := OrderedCollection new.
	[ (GtLJsonLinesFile on: self file)
		linesDo: [ :aDictionary :aPlace | theLines add: aDictionary ]
		problems: theProblems ]
		on: Error
		do: [ :anError | 
			theProblems
				removeAll;
				add: 'journal not readable: ' , anError messageText asString.
			theLines removeAll ].
	readProblems := theProblems asArray.
	^ theLines asArray
]

{ #category : 'initialization' }
GtLWorkbenchJournal >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	readProblems := #().
	writeProblems := OrderedCollection new
]
