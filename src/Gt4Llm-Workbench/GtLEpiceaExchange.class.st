"
I build the steps of the two explicit code operations of a work session (never automatic): Gather (the manager reads the session's own Epicea changes since its baseline from the installation's ombu files, also of a stopped or crashed image; the operation's result is a preview to apply selectively in the manager) and Sync (the manager's changes after a checkpoint are applied in the running image, with a report).
"
Class {
	#name : 'GtLEpiceaExchange',
	#superclass : 'Object',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'instance creation' }
GtLEpiceaExchange class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'steps' }
GtLEpiceaExchange >> addGatherStepsTo: anOperation [
	"The manager reads the session's own Epicea work from the installation's ombu files: no control channel, so a stopped or crashed image is gathered too, across its VM sessions."

	| aFile aStores theEntries |
	aFile := self gatheredFile.
	(anOperation
		addStep: 'Read the Epicea baselines'
		do: [ :aStep | 
			aStores := GtLWorkSessionEpiceaStores of: workSession.
			aStep
				message: aStores baselines size printString , ' VM sessions, '
						, aStores storeFiles size printString , ' Epicea stores' ])
		intent: 'finds the session image''s Epicea stores and where its own work begins'.
	(anOperation
		addStep: 'Read the session''s changes from disk'
		do: [ :aStep | 
			theEntries := aStores entries.
			aFile write: theEntries.
			aStep message: theEntries size printString , ' changes' ])
		intent: 'reads the changes from the ombu files and writes them to the gathered file; the image is not touched'.
	(anOperation
		addStep: 'Preview the changes'
		do: [ :aStep | 
			| aPreview |
			aPreview := GtLGatheredChanges workSession: workSession file: aFile.
			anOperation result: aPreview.
			aStep message: aPreview entries size printString , ' changes to review' ])
		intent: 'shows the changes to review; nothing is applied here'
]

{ #category : 'steps' }
GtLEpiceaExchange >> addSyncStepsTo: anOperation after: aCheckpointOrNil [
	"The sync file is recorded as sent before the running image applies it, and the spec gets the startup step that replays sent files: every later start replays it too, also after a quit without saving."

	| aFile |
	aFile := self nextSyncFile.
	(anOperation
		addStep: 'Write the changes'
		do: [ :aStep | 
			self
				writeSyncFile: aFile
				after: aCheckpointOrNil
				step: aStep ])
		beCommitPoint: 'writes this image''s changes after the checkpoint to a sync file and records it as sent: from here every later start replays them, also when applying them now fails'.
	(anOperation
		addStep: 'Apply them in the image'
		do: [ :aStep | 
			aStep
				message: (self
						evaluate: 'GtLApplySentChangesStep applyFile: ' , aFile file fullName printString)
						asString ])
		intent: 'the session image applies the changes to its code now; if this fails, its next start still replays them'.
	(anOperation
		addStep: 'Read the report'
		do: [ :aStep | 
			aFile isApplied
				ifFalse: [ self error: 'the image wrote no report for ' , aFile file basename ].
			anOperation result: aFile report.
			aStep message: aFile report summary ])
		intent: 'reads the image''s report of what it applied'
]

{ #category : 'private' }
GtLEpiceaExchange >> evaluate: aSource [
	| aResult |
	aResult := workSession controlChannel evaluate: aSource.
	aResult isSuccess ifFalse: [ self error: aResult errorText ].
	^ aResult value
]

{ #category : 'accessing' }
GtLEpiceaExchange >> gatheredFile [
	"Outside changes/: a gathered file is never applied by the session image's startup."

	^ GtLEpiceaChangesFile on: workSession directory / 'gathered' / 'changes.ombu'
]

{ #category : 'accessing' }
GtLEpiceaExchange >> nextSyncFile [
	^ (GtLSentChanges in: workSession directory) nextSyncFile
]

{ #category : 'initialization' }
GtLEpiceaExchange >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'private - sync' }
GtLEpiceaExchange >> writeSyncFile: aFile after: aCheckpointOrNil step: aStep [
	| theEntries |
	theEntries := workSession environment epicea
			entriesAfter: (aCheckpointOrNil ifNotNil: [ :aCheckpoint | aCheckpoint reference ]).
	aFile write: theEntries.
	(GtLSentChanges in: workSession directory)
		record: aFile
		changes: theEntries size
		at: workSession now.
	workSession ensureReplayAtStart: aStep.
	aStep
		message: theEntries size printString , ' changes in ' , aFile file basename
]
