"
I keep a work session's own work when its image quits without saving or is killed, so that its next start replays it.

The image keeps on disk everything up to its latest start; only the work of the VM session that quits is unsaved ({{gtMethod:GtLWorkSessionEpiceaStores>>#entriesSinceLastStart}}). After the image process ended I write that work to a changes file and record it in `changes/sent.json`, as {{gtClass:GtLCarriedWork}}, my superclass, does. A plan that ends the image names my file when it is made ({{gtMethod:GtLUnsavedWork>>#keepAction}}, the step {{gtClass:GtLKeepUnsavedWorkAction}}); when the work cannot be read, the plan says the quit or the kill loses it.
"
Class {
	#name : 'GtLUnsavedWork',
	#superclass : 'GtLCarriedWork',
	#category : 'Gt4Llm-Workbench-OwnWork',
	#package : 'Gt4Llm-Workbench',
	#tag : 'OwnWork'
}

{ #category : 'instance creation' }
GtLUnsavedWork class >> workSession: aWorkSession fileNamed: aFileName [
	^ self new setWorkSession: aWorkSession fileNamed: aFileName
]

{ #category : 'accessing' }
GtLUnsavedWork >> entriesToCarry [
	"Unsaved work keeps every own entry of the VM session that quit."

	^ self ownEntries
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

{ #category : 'steps' }
GtLUnsavedWork >> keepAction [
	"The plan step that keeps this work after the image process ended."

	^ GtLKeepUnsavedWorkAction
		file: file file basename
		ownChanges: self ownEntriesText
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

{ #category : 'initialization' }
GtLUnsavedWork >> setWorkSession: aWorkSession fileNamed: aFileName [
	"The changes file a plan named when it was made."

	self setWorkSession: aWorkSession.
	file := GtLEpiceaChangesFile on: aWorkSession directory / 'changes' / aFileName
]
