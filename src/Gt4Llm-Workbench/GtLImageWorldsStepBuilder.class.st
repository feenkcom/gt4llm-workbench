"
I build the steps of Open a GT window and Close all worlds: each asks the running image, through its image controller, to open one marked world or to close all of them, and after opening the launch mode adds what it shows there (the ACP tab). The image keeps running and its services stay up.
"
Class {
	#name : 'GtLImageWorldsStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'building' }
GtLImageWorldsStepBuilder >> addCloseWorldsStepsTo: anOperation [
	(anOperation
		addStep: 'Close all worlds'
		do: [ :aStep | self imageController evaluateWorlds: 'closeAll' in: aStep ])
		beCommitPoint: 'the session image closes every world it shows and keeps running headless; its services stay up'
]

{ #category : 'building' }
GtLImageWorldsStepBuilder >> addOpenWorldStepsTo: anOperation [
	(anOperation
		addStep: 'Open one marked world'
		do: [ :aStep | self imageController evaluateWorlds: 'openOneWorld' in: aStep ])
		beCommitPoint: 'the session image opens one GT world with the session''s title and colour; if a world is open already, it only marks it'.
	workSession launchMode addOpenGtWindowStepsTo: anOperation for: workSession
]

{ #category : 'accessing' }
GtLImageWorldsStepBuilder >> label [
	^ 'Image worlds'
]
