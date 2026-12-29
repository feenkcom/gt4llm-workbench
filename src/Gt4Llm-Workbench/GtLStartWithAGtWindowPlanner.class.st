"
I plan Start with a GT window: a start of the agent image, which shows a GT window from this start on.

My kind is {{gtMethod:GtLOperationKind class>>#startWithAGtWindow}}, for a work session whose image starts headless: a headless image cannot open a window later. My steps are those of {{gtClass:GtLStartImagePlanner}}, with {{gtClass:GtLUseAGtWindowAction}} right after the guard, which makes the work session start its image with a window.
"
Class {
	#name : 'GtLStartWithAGtWindowPlanner',
	#superclass : 'GtLStartImagePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStartWithAGtWindowPlanner >> addStartStepsTo: aPlan from: aFacts [
	self addNoLiveImageGuardTo: aPlan from: aFacts.
	self
		add: GtLUseAGtWindowAction new
		to: aPlan
		from: aFacts.
	self addStartStepsAfterTheGuardTo: aPlan from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLStartWithAGtWindowPlanner >> kindKey [
	^ #startWithAGtWindow
]
