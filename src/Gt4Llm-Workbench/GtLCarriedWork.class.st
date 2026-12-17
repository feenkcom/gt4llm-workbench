"
I carry a work session's own work into the image that replaces its image (Refresh, Update). I read the work session's own Epicea entries since its first start from the old image's stores, write them as a changes file and record it in changes/sent.json, so every start of the new image replays it. I add the startup step that replays the files of changes/sent.json when the spec has none.
"
Class {
	#name : 'GtLCarriedWork',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'file',
		'stores'
	],
	#category : 'Gt4Llm-Workbench-OwnWork',
	#package : 'Gt4Llm-Workbench',
	#tag : 'OwnWork'
}

{ #category : 'instance creation' }
GtLCarriedWork class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'steps' }
GtLCarriedWork >> addStepsTo: anOperation [
	"The carry is undone only before the swap: after it, the carried file is the only copy of the session's work in the new image."

	| aCarry |
	aCarry := (anOperation
			addStep: 'Carry the session''s own work'
			do: [ :aStep | self carry: aStep ])
			intent: 'writes the session''s ' , self ownEntriesText
					, ' since its first start (from the old image''s Epicea stores) to changes/'
					, file file basename
					, ' and records it in changes/sent.json: every start of the new image replays it; if the image is not swapped in, the file and its record are removed again'.
	anOperation
		addEndAction: [ :anEndedOperation | 
			(anEndedOperation isDone or: [ anEndedOperation isCommittedAfter: aCarry ])
				ifFalse: [ self rollBack ] ]
]

{ #category : 'steps' }
GtLCarriedWork >> carry: aStep [
	| theEntries |
	theEntries := self ownEntries.
	theEntries
		ifEmpty: [ ^ aStep decided: 'the session has no own changes: nothing to carry' ].
	file write: theEntries.
	(GtLSentChanges in: workSession directory)
		record: file
		changes: theEntries size
		at: workSession now.
	workSession ensureReplayAtStart: aStep.
	aStep
		message: theEntries size printString , ' own changes carried in ' , file file basename
]

{ #category : 'accessing' }
GtLCarriedWork >> file [
	^ file
]

{ #category : 'accessing' }
GtLCarriedWork >> filePrefix [
	^ 'carried-'
]

{ #category : 'gt-extensions' }
GtLCarriedWork >> gtOwnWorkFor: aView [
	<gtView>
	| aProblem |
	aProblem := [ self ownEntries.
		nil ] on: Error do: [ :anError | anError messageText asString ].
	aProblem
		ifNotNil: [ ^ aView textEditor
				title: 'Own work';
				priority: 10;
				question: self ownWorkQuestion;
				text: [ 'The own work cannot be read now, so it would be lost: ' , aProblem ] ].
	^ aView columnedList
		title: 'Own work';
		priority: 10;
		question: self ownWorkQuestion;
		items: [ self ownEntries ];
		column: 'Change' text: [ :each | each content printString ]
]

{ #category : 'accessing' }
GtLCarriedWork >> nextFileName [
	| aNumber |
	aNumber := ((GtLSentChanges in: workSession directory) entries
			count: [ :each | (each at: 'name') beginsWith: self filePrefix ]) + 1.
	^ self filePrefix , aNumber printString , '.ombu'
]

{ #category : 'accessing' }
GtLCarriedWork >> ownEntries [
	"An image that never started with this workbench has no baseline and no own work; a store that cannot be read fails the carry, because carrying nothing would replace the image without the session's work."

	stores baselines ifEmpty: [ ^ #() ].
	^ stores entries
]

{ #category : 'printing' }
GtLCarriedWork >> ownEntriesText [
	^ [ | aCount |
	aCount := self ownEntries size.
	aCount printString , ' own change'
		, (aCount = 1 ifTrue: [ '' ] ifFalse: [ 's' ]) ]
		on: Error
		do: [ :anError | 'own changes (not readable now: ' , anError messageText asString , ')' ]
]

{ #category : 'gt-extensions' }
GtLCarriedWork >> ownWorkQuestion [
	^ 'Which own changes of this session would Update or Refresh image carry into the new image?'
]

{ #category : 'printing' }
GtLCarriedWork >> printOn: aStream [
	aStream
		nextPutAll: 'carry into ';
		nextPutAll: file file basename
]

{ #category : 'carrying' }
GtLCarriedWork >> rollBack [
	"The old image stays: it has this work already, so the file it would replay at its next start is dropped."

	(GtLSentChanges in: workSession directory) forget: file.
	file file ensureDelete
]

{ #category : 'initialization' }
GtLCarriedWork >> setWorkSession: aWorkSession [
	"The stores are those of the image the plan replaces: provisioning points the work session at image.new before the carry runs."

	workSession := aWorkSession.
	stores := GtLWorkSessionEpiceaStores of: aWorkSession.
	file := GtLEpiceaChangesFile
			on: aWorkSession directory / 'changes' / self nextFileName
]
