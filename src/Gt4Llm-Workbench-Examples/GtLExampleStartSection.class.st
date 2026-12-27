"
I am GT's Start section (`GtHomeMultiCardGetStartedSection`) as a GT home shows it, but built in the example's own process.

A GT home builds its sections in asynchronous futures, in worker processes that do not see the enablement an example puts in place for its own process ({{gtClass:GtLWorkbenchEnablementVariable}}). I rebuild the section on `requestWidgetUpdate` as the home does ({{gtMethod:GtLExampleStartSection>>#updateWidget}}), but as a task of my own element rather than in a future, so an example sees the workbench's Start card appear and disappear with the enablement it set. Used by {{gtMethod:GtLWorkbenchEnablementExamples>>#startCardAppearsAndDisappearsInTheStartSection}} and {{gtMethod:GtLWorkbenchEnablementExamples>>#theImageStartActivatesAndShowsTheCard}}.
"
Class {
	#name : 'GtLExampleStartSection',
	#superclass : 'BrVerticalPane',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
