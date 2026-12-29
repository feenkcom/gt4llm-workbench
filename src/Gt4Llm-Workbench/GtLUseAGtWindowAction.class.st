"
I am the step of Start with a GT window that makes the work session's image start with a GT window: an interactive VM and one marked world, written into the descriptor.

The choice is kept for the next starts too ({{gtMethod:GtLWorkSession>>#useAGtWindow}}), so I have no undo: a start that fails after me leaves the choice made. {{gtClass:GtLStartWithAGtWindowPlanner}} adds me after the guard that no image of the installation runs, before the start's steps.
"
Class {
	#name : 'GtLUseAGtWindowAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLUseAGtWindowAction class >> jsonType [
	^ 'session.useGtWindow'
]

{ #category : 'accessing' }
GtLUseAGtWindowAction >> intent [
	^ 'writes an interactive VM and one marked world into the descriptor; the image keeps them for its next starts'
]

{ #category : 'accessing' }
GtLUseAGtWindowAction >> label [
	^ 'Choose a GT window'
]

{ #category : 'running' }
GtLUseAGtWindowAction >> performIn: aContext [
	(self workSessionIn: aContext) useAGtWindow.
	aContext
		message: 'the image starts with a GT VM and one marked world from now on'
]
