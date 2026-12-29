"
I am the last step of a plan that ends an image without saving: I keep the work session's own work of its latest VM session for its next start.

The plans are those of Stop without saving, of a Stop image that cannot save, and of Kill image.

My parameters are the changes file the plan names in the session's `changes/` folder and the own changes the plan counted, which my intent says in words. I write that work through {{gtClass:GtLUnsavedWork}} and record the file in `changes/sent.json`, so the next start replays it. My type is session.keepUnsavedWork.
"
Class {
	#name : 'GtLKeepUnsavedWorkAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-OwnWork',
	#package : 'Gt4Llm-Workbench',
	#tag : 'OwnWork'
}

{ #category : 'instance creation' }
GtLKeepUnsavedWorkAction class >> file: aFileName ownChanges: aText [
	^ self new
		at: #file put: aFileName;
		at: #ownChanges put: aText;
		yourself
]

{ #category : 'declaring' }
GtLKeepUnsavedWorkAction class >> jsonType [
	^ 'session.keepUnsavedWork'
]

{ #category : 'declaring' }
GtLKeepUnsavedWorkAction class >> parameters [
	^ {GtLActionParameter named: #file kind: #string.
		GtLActionParameter named: #ownChanges kind: #string}
]

{ #category : 'accessing' }
GtLKeepUnsavedWorkAction >> intent [
	^ 'writes the session''s ' , (self at: #ownChanges)
		, ' since its latest start (from its Epicea stores) to changes/'
		, (self at: #file)
		, ' and records it in changes/sent.json: its next start replays them'
]

{ #category : 'accessing' }
GtLKeepUnsavedWorkAction >> label [
	^ 'Keep the unsaved work'
]

{ #category : 'running' }
GtLKeepUnsavedWorkAction >> performIn: aContext [
	^ (GtLUnsavedWork
		workSession: (self workSessionIn: aContext)
		fileNamed: (self at: #file)) carry: aContext
]
