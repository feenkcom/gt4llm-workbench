"
I am the preview of the changes gathered from a session image: its Epicea entries since its baseline, shown with GT's Epicea views. The user selects the ones to keep and applies them to the manager image; the per-entry report says what was applied. Nothing is applied before that.
"
Class {
	#name : 'GtLGatheredChanges',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'changesFile',
		'entries',
		'selected',
		'report'
	],
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'instance creation' }
GtLGatheredChanges class >> workSession: aWorkSession file: aChangesFile [
	^ self new setWorkSession: aWorkSession file: aChangesFile
]

{ #category : 'applying' }
GtLGatheredChanges >> applyAsOperation [
	"The operation Apply gathered changes for my selection, with its plan, progress and trace; its result is the report."

	^ workSession submitOperation: #applyGatheredChanges with: self
]

{ #category : 'applying' }
GtLGatheredChanges >> applySelected [
	^ self applySelectedReporting: [ :aDone :aTotal |  ]
]

{ #category : 'applying' }
GtLGatheredChanges >> applySelectedIn: aStep [
	^ self
		applySelectedReporting: [ :aDone :aTotal | 
			aStep
				progress: aDone
				of: aTotal
				unit: 'changes' ]
]

{ #category : 'applying' }
GtLGatheredChanges >> applySelectedReporting: aProgressBlock [
	"Applies the selected changes to the manager image one by one (through the workbench's Epicea seam), tells aProgressBlock how many are done of how many, and keeps the per-entry report."

	| theEntries |
	theEntries := self selectedEntries.
	report := GtLChangesApplyReport new.
	theEntries
		doWithIndex: [ :each :anIndex | 
			report apply: each with: workSession environment epicea.
			aProgressBlock value: anIndex value: theEntries size ].
	report fileName: changesFile file basename.
	^ report
]

{ #category : 'selecting' }
GtLGatheredChanges >> deselect: anEntry [
	selected remove: anEntry ifAbsent: [  ]
]

{ #category : 'accessing' }
GtLGatheredChanges >> entries [
	^ entries
]

{ #category : 'gt-extensions' }
GtLGatheredChanges >> gtChangesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Changes';
		priority: 10;
		question: 'Which changes did the session image make, and which of them will I apply to the manager image?';
		items: [ entries ];
		column: 'Apply'
			text: [ :each | (self isSelected: each) ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
			width: 50;
		column: 'Change' text: [ :each | each content printString ];
		contextItemLabel: 'Apply or leave out'
			action: [ :anElement :anEntry | 
				self toggle: anEntry.
				anElement phlow syncUpdate ];
		actionButtonLabel: 'Apply selected'
			action: [ :aButton | aButton phlow spawnObject: self applyAsOperation ]
]

{ #category : 'gt-extensions' }
GtLGatheredChanges >> gtEpiceaFor: aView [
	<gtView>
	^ aView forward
		title: 'Epicea';
		priority: 20;
		question: 'What does each gathered change do to the code (GT''s Epicea view, with diffs)?';
		object: [ GtEpiceaExplicitLog on: entries ];
		view: #gtViewEntriesListFor:
]

{ #category : 'selecting' }
GtLGatheredChanges >> isSelected: anEntry [
	^ selected includes: anEntry
]

{ #category : 'printing' }
GtLGatheredChanges >> printOn: aStream [
	aStream
		print: entries size;
		nextPutAll: ' changes gathered from ';
		nextPutAll: workSession name;
		nextPutAll: ', ';
		print: self selectedEntries size;
		nextPutAll: ' selected'
]

{ #category : 'accessing' }
GtLGatheredChanges >> report [
	^ report
]

{ #category : 'selecting' }
GtLGatheredChanges >> select: anEntry [
	selected add: anEntry
]

{ #category : 'accessing' }
GtLGatheredChanges >> selectedEntries [
	^ entries select: [ :each | selected includes: each ]
]

{ #category : 'initialization' }
GtLGatheredChanges >> setWorkSession: aWorkSession file: aChangesFile [
	"All entries are selected at first; the user leaves out the ones not to keep."

	workSession := aWorkSession.
	changesFile := aChangesFile.
	entries := aChangesFile entries asArray.
	selected := IdentitySet withAll: entries
]

{ #category : 'selecting' }
GtLGatheredChanges >> toggle: anEntry [
	(self isSelected: anEntry)
		ifTrue: [ self deselect: anEntry ]
		ifFalse: [ self select: anEntry ]
]
