"
I keep a work session's own work when its image quits without saving. After the image process ended I read the work session's own Epicea entries of its latest VM session from its stores, write them as a changes file and record it in changes/sent.json, so its next start replays them. Only work I cannot read is lost, and then the plan says so.
"
Class {
	#name : 'GtLUnsavedWork',
	#superclass : 'GtLCarriedWork',
	#category : 'Gt4Llm-Workbench-OwnWork',
	#package : 'Gt4Llm-Workbench',
	#tag : 'OwnWork'
}

{ #category : 'steps' }
GtLUnsavedWork >> addStepsTo: anOperation [
	(anOperation
		addStep: 'Keep the unsaved work'
		do: [ :aStep | self carry: aStep ])
		intent: 'writes the session''s ' , self ownEntriesText
				, ' since its latest start (from its Epicea stores) to changes/'
				, file file basename
				, ' and records it in changes/sent.json: its next start replays them'
]

{ #category : 'accessing' }
GtLUnsavedWork >> filePrefix [
	^ 'unsaved-'
]

{ #category : 'testing' }
GtLUnsavedWork >> isReadable [
	^ [ self ownEntries.
	true ] on: Error do: [ :anError | anError return: false ]
]

{ #category : 'accessing' }
GtLUnsavedWork >> ownEntries [
	"The image keeps everything before its latest start: only the work of the VM session that quits is unsaved."

	^ stores entriesSinceLastStart
]

{ #category : 'gt-extensions' }
GtLUnsavedWork >> ownWorkQuestion [
	^ 'Which own changes of the VM session that runs now would a quit without saving keep for the next start?'
]

{ #category : 'printing' }
GtLUnsavedWork >> printOn: aStream [
	aStream
		nextPutAll: 'keep unsaved work in ';
		nextPutAll: file file basename
]
