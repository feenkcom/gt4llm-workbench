"
I plan Update image: the steps of Refresh image, then the start of the new image.

My kind is {{gtMethod:GtLOperationKind class>>#updateImage}}. I compose the steps of my superclass {{gtClass:GtLRefreshImagePlanner}} with the start steps of {{gtClass:GtLStartImagePlanner}}, from the same facts.
"
Class {
	#name : 'GtLUpdateImagePlanner',
	#superclass : 'GtLRefreshImagePlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLUpdateImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	self addRefreshStepsTo: aPlan from: aFacts.
	GtLStartImagePlanner new addStartStepsTo: aPlan from: aFacts.
	^ aPlan
]

{ #category : 'accessing' }
GtLUpdateImagePlanner >> kindKey [
	^ #updateImage
]
