"
I group Beacon signals into events with one stack per correlation key, so that interleaved operations do not nest into each other.

On one shared stack they would. A start signal opens an event ({{gtClass:GtLLogEvent}}) inside the open event of its key, or among my root entries; an end closes it. A one-shot signal goes to the open event of its key or, when none is open (a refusal, a client's signal outside any operation), stands on its own among my root entries ({{gtMethod:GtLEventsGrouper>>#rootEntries}}). The grouping is the same for signals as they are emitted ({{gtMethod:GtLEventsGrouper>>#process:}}) and for a log file read back ({{gtMethod:GtLEventsGrouper>>#processAll:}}); my Events view is the tree of what I grouped.
"
Class {
	#name : 'GtLEventsGrouper',
	#superclass : 'Object',
	#instVars : [
		'stacks',
		'rootEntries'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'accessing' }
GtLEventsGrouper >> eventOf: aKey [
	^ self rootEvents detect: [ :each | each correlationKey = aKey ] ifNone: [ nil ]
]

{ #category : 'views' }
GtLEventsGrouper >> gtEventsFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Events';
		priority: 10;
		items: [ self rootEntries ];
		children: [ :each | each logChildren ];
		column: 'Time' text: [ :each | each logTimeText ] width: 100;
		column: 'Signal' text: [ :each | each logSignalText ] width: 160;
		column: 'Key' text: [ :each | each logKeyText ] width: 140;
		column: 'What' text: [ :each | each logWhatText ];
		column: 'Duration' text: [ :each | each logDurationText ] width: 80
]

{ #category : 'initialization' }
GtLEventsGrouper >> initialize [
	super initialize.
	stacks := Dictionary new.
	rootEntries := OrderedCollection new
]

{ #category : 'grouping' }
GtLEventsGrouper >> process: aSignal [
	| aStack |
	aStack := stacks at: aSignal correlationKey ifAbsentPut: [ OrderedCollection new ].
	aSignal isStartSignalType
		ifTrue: [ | anEvent |
			anEvent := aSignal class eventType new.
			anEvent addSignal: aSignal.
			aStack isEmpty
				ifTrue: [ rootEntries add: anEvent ]
				ifFalse: [ aStack last addSubEvent: anEvent ].
			^ aStack addLast: anEvent ].
	aStack isEmpty ifTrue: [ ^ rootEntries add: aSignal ].
	aStack last addSignal: aSignal.
	aSignal isEndSignalType ifTrue: [ aStack removeLast ]
]

{ #category : 'grouping' }
GtLEventsGrouper >> processAll: theSignals [
	"A log file holds the Beacon signals of other code too: only the ones a logger of the workbench's signals takes are grouped."

	theSignals
		do: [ :each | (GtLBeaconSignal handlesAnnouncement: each) ifTrue: [ self process: each ] ]
]

{ #category : 'accessing' }
GtLEventsGrouper >> rootEntries [
	"The events and the lone signals, in the order they started."

	^ rootEntries
]

{ #category : 'accessing' }
GtLEventsGrouper >> rootEvents [
	^ rootEntries select: [ :each | each isKindOf: GtLLogEvent ]
]
