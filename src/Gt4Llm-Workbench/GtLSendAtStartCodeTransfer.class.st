"
I send the manager's Epicea changes to a new session image at its first start: all of them, or those after my checkpoint, written with OmFileStore to changes/start.ombu before the image starts. The image applies them once (GtLApplySentChangesStep) and reports each entry. A second start, a Retry or a Refresh does not send again.
"
Class {
	#name : 'GtLSendAtStartCodeTransfer',
	#superclass : 'GtLCodeTransfer',
	#instVars : [
		'checkpoint'
	],
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'instance creation' }
GtLSendAtStartCodeTransfer class >> after: aCheckpoint [
	^ self new checkpoint: aCheckpoint
]

{ #category : 'instance creation' }
GtLSendAtStartCodeTransfer class >> all [
	^ self new
]

{ #category : 'persistence' }
GtLSendAtStartCodeTransfer class >> jsonType [
	^ 'epicea'
]

{ #category : 'steps' }
GtLSendAtStartCodeTransfer >> addStepsBeforeStartTo: anOperation for: aWorkSession [
	anOperation
		addStep: 'Send changes'
		do: [ :aStep | self send: aWorkSession step: aStep ]
]

{ #category : 'accessing' }
GtLSendAtStartCodeTransfer >> checkpoint [
	^ checkpoint
]

{ #category : 'accessing' }
GtLSendAtStartCodeTransfer >> checkpoint: aCheckpoint [
	checkpoint := aCheckpoint
]

{ #category : 'form' }
GtLSendAtStartCodeTransfer >> formChoice [
	^ checkpoint ifNil: [ #all ] ifNotNil: [ #afterCheckpoint ]
]

{ #category : 'form' }
GtLSendAtStartCodeTransfer >> formText [
	^ checkpoint ifNil: [ '' ] ifNotNil: [ :aCheckpoint | aCheckpoint name ]
]

{ #category : 'accessing' }
GtLSendAtStartCodeTransfer >> label [
	^ checkpoint
		ifNil: [ 'Epicea: send all changes at start' ]
		ifNotNil: [ :aCheckpoint | 'Epicea: send the changes after ' , aCheckpoint name , ' at start' ]
]

{ #category : 'validation' }
GtLSendAtStartCodeTransfer >> problemsFor: aRequest [
	"A checkpoint outside the manager's current Epicea chain (from an earlier manager session) is never offered as if it worked."

	| theProblems |
	aRequest ifNil: [ ^ #() ].
	theProblems := OrderedCollection new.
	(aRequest spec startupSteps anySatisfy: [ :each | each appliesSentChanges ])
		ifFalse: [ theProblems add: 'the image has no startup step that applies the sent changes' ].
	(checkpoint notNil
		and: [ (aRequest workbench checkpoints isAvailable: checkpoint) not ])
		ifTrue: [ theProblems
				add: 'the checkpoint ' , checkpoint name
						, ' is outside this manager session''s Epicea log (the manager image was restarted): choose another checkpoint or send all changes' ].
	^ theProblems asArray
]

{ #category : 'converting' }
GtLSendAtStartCodeTransfer >> readSpecParameters: aDictionary [
	checkpoint := (aDictionary at: 'checkpoint' ifAbsent: [ nil ])
			ifNotNil: [ :aCheckpointDictionary | GtLCheckpoint fromDictionary: aCheckpointDictionary ]
]

{ #category : 'accessing' }
GtLSendAtStartCodeTransfer >> reference [
	^ checkpoint ifNotNil: [ :aCheckpoint | aCheckpoint reference ]
]

{ #category : 'steps' }
GtLSendAtStartCodeTransfer >> send: aWorkSession step: aStep [
	"Once per session: the record of the sent changes, not the file's existence, says it was sent. The session image replays it at every start, so a Retry, Refresh or Update needs no second send."

	| aFile aSent theEntries |
	aFile := self startChangesFileOf: aWorkSession.
	aSent := GtLSentChanges in: aWorkSession directory.
	(aSent includes: aFile file basename)
		ifTrue: [ ^ aStep
				message: 'sent before: ' , aFile file basename , ', replayed at every start' ].
	theEntries := aWorkSession environment epicea entriesAfter: self reference.
	aFile write: theEntries.
	aSent
		record: aFile
		changes: theEntries size
		at: aWorkSession now.
	aStep
		message: theEntries size printString , ' changes in ' , aFile file basename
]

{ #category : 'accessing' }
GtLSendAtStartCodeTransfer >> startChangesFileOf: aWorkSession [
	^ GtLEpiceaChangesFile on: aWorkSession directory / 'changes' / 'start.ombu'
]

{ #category : 'converting' }
GtLSendAtStartCodeTransfer >> writeSpecParametersTo: aDictionary [
	checkpoint
		ifNotNil: [ aDictionary at: 'checkpoint' put: checkpoint asDictionary ]
]
