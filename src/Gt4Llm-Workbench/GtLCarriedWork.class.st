"
I carry a work session's own work into the image that replaces its image, in a Refresh or an Update.

I read the own work since the first start from the old image's Epicea stores ({{gtClass:GtLWorkSessionEpiceaStores}}), write the changes that no earlier carried file holds to a changes file named after the carrying operation (`changes/carried-<operation id>.ombu`), record it in `changes/sent.json` ({{gtClass:GtLSentChanges}}), and add the startup step that replays those files when the spec has none ({{gtMethod:GtLWorkSession>>#ensureReplayAtStart:}}). So every start of the new image replays the work.

Changes an earlier carry recorded are not carried again: a Refresh keeps the installation's stores, and the new image replays that file already. A store that cannot be read fails the carry, since replacing the image without its work would lose it. The step session.carryOwnWork ({{gtClass:GtLCarryOwnWorkAction}}) uses me; its undo drops my file again ({{gtMethod:GtLCarriedWork>>#rollBack}}), since the old image still has the work.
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

{ #category : 'accessing' }
GtLCarriedWork class >> fileNameOf: anOperationId [
	"carried-<operation id>.ombu, with any character a file name should not hold as a dash."

	^ 'carried-'
		, (anOperationId
				collect: [ :each | 
					(each isAlphaNumeric or: [ '-_.' includes: each ])
						ifTrue: [ each ]
						ifFalse: [ $- ] ]) , '.ombu'
]

{ #category : 'instance creation' }
GtLCarriedWork class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'instance creation' }
GtLCarriedWork class >> workSession: aWorkSession fileNamed: aBasename [
	"The carry into a file a plan named, read back by its step and its undo."

	^ (self workSession: aWorkSession) useFileNamed: aBasename
]

{ #category : 'instance creation' }
GtLCarriedWork class >> workSession: aWorkSession operation: anOperationId [
	"The carry of the operation anOperationId, into the file named by it (fileNameOf:): a name no other carry ever takes, also after an Undo forgot an earlier carry."

	^ (self workSession: aWorkSession)
		useFileNamed: (self fileNameOf: anOperationId)
]

{ #category : 'accessing' }
GtLCarriedWork >> carriedFileNames [
	^ self carriedFiles collect: [ :each | each file basename ]
]

{ #category : 'accessing' }
GtLCarriedWork >> carriedFiles [
	"The files of earlier carries that changes/sent.json records: the new image replays them."

	^ ((GtLSentChanges in: workSession directory) files
		select: [ :each | (each file basename beginsWith: self filePrefix) and: [ each file exists ] ])
		asArray
]

{ #category : 'accessing' }
GtLCarriedWork >> carriedKeys [
	^ (self carriedFiles
		flatCollect: [ :each | each entries collect: [ :anEntry | self keyOf: anEntry ] ])
		asSet
]

{ #category : 'steps' }
GtLCarriedWork >> carry: aContext [
	"The own entries that an earlier carry recorded in changes/sent.json are not carried again: every start of the new image replays that file too (an Update after a Refresh, which keeps the installation's Epicea stores)."

	| theEntries |
	self ownEntries
		ifEmpty: [ ^ aContext decided: 'the session has no own changes: nothing to carry' ].
	theEntries := self entriesToCarry.
	theEntries
		ifEmpty: [ ^ aContext
				decided: 'the session''s own changes are carried already, in '
						, (', ' join: self carriedFileNames) , ': nothing to carry' ].
	file write: theEntries.
	(GtLSentChanges in: workSession directory)
		record: file
		changes: theEntries size
		at: workSession now.
	workSession ensureReplayAtStart: aContext.
	aContext
		message: theEntries size printString , ' own changes carried in ' , file file basename
]

{ #category : 'steps' }
GtLCarriedWork >> carryIntent [
	^ 'writes the session''s ' , self ownEntriesText
		, ' since its first start (from the old image''s Epicea stores) to changes/'
		, file file basename
		, ' and records it in changes/sent.json: every start of the new image replays it; if the image is not swapped in, the file and its record are removed again'
]

{ #category : 'accessing' }
GtLCarriedWork >> entriesToCarry [
	"The own entries that no earlier carried file holds."

	| theCarried |
	theCarried := self carriedKeys.
	^ self ownEntries reject: [ :each | theCarried includes: (self keyOf: each) ]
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
GtLCarriedWork >> keyOf: anEntry [
	"An own change as a carried file keeps it: its time, author and change, so the same change of the old image's store is recognised in a file that carried it."

	^ {(anEntry tags at: #time ifAbsent: [ nil ]) printString.
		(anEntry tags at: #author ifAbsent: [ nil ]) printString.
		anEntry content printString}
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
	aCount := self entriesToCarry size.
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
	workSession system host deleteTree: file file
]

{ #category : 'initialization' }
GtLCarriedWork >> setWorkSession: aWorkSession [
	"The stores are those of the image the plan replaces, the work session's own until the swap."

	workSession := aWorkSession.
	stores := GtLWorkSessionEpiceaStores
			sessionDirectory: aWorkSession directory
			ombuDirectory: aWorkSession installation directory / 'pharo-local' / 'ombu-sessions'.
	file := GtLEpiceaChangesFile
			on: aWorkSession directory / 'changes' / self nextFileName
]

{ #category : 'initialization' }
GtLCarriedWork >> useFileNamed: aBasename [
	file := GtLEpiceaChangesFile on: workSession directory / 'changes' / aBasename
]
