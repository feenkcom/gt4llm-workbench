"
I am GT's Start section (GtHomeMultiCardGetStartedSection) as a GtHome shows it, rebuilt on requestWidgetUpdate as a GtHome does, but in the example's own process: GtHome builds its sections in asynchronous futures, in worker processes that do not see the enablement an example put in place for its process (GtLWorkbenchEnablementVariable).
"
Class {
	#name : 'GtLExampleStartSection',
	#superclass : 'BrVerticalPane',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'initialization' }
GtLExampleStartSection >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent.
	self updateWidget
]

{ #category : 'updating' }
GtLExampleStartSection >> requestWidgetUpdate [
	self enqueueTask: (BlTaskAction new action: [ self updateWidget ])
]

{ #category : 'updating' }
GtLExampleStartSection >> updateWidget [
	self
		removeChildren;
		addChild: GtHomeMultiCardGetStartedSection new create
]
