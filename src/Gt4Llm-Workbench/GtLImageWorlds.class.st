"
I build the steps of Open a GT window and Close all worlds: each asks the running image, through its image controller, to open one marked world or to close all of them, and after opening the launch mode adds what it shows there (the ACP tab). The image keeps running and its services stay up.
"
Class {
	#name : 'GtLImageWorlds',
	#superclass : 'GtLWorkSessionPlan',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'building' }
GtLImageWorlds >> addCloseWorldsStepsTo: anOperation [
	(anOperation
		addStep: 'Close all worlds'
		do: [ :aStep | self imageController evaluateWorlds: 'closeAll' in: aStep ])
		beCommitPoint: 'the session image closes every world it shows and keeps running headless; its services stay up'
]

{ #category : 'building' }
GtLImageWorlds >> addOpenWorldStepsTo: anOperation [
	(anOperation
		addStep: 'Open one marked world'
		do: [ :aStep | self imageController evaluateWorlds: 'openOneWorld' in: aStep ])
		beCommitPoint: 'the session image opens one GT world with the session''s title and colour; if a world is open already, it only marks it'.
	workSession launchMode addOpenGtWindowStepsTo: anOperation for: workSession
]

{ #category : 'accessing' }
GtLImageWorlds >> label [
	^ 'Image worlds'
]
