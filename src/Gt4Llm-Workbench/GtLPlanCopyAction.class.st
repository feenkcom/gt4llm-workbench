"
I am the step of a copy of an installation that decides which entries are copied and which are linked.

I run on fresh state, read when I run and not the monitor's latest probe: the copy is refused when an image runs from the source at that moment, and the installation folder is emptied first, so a Retry or Refresh replaces a partial copy ({{gtMethod:GtLCopyInstallationImageSource>>#planCopyFor:step:}}, which follows the copy plan, {{gtClass:GtLCopyPlan}}). In a Refresh or Update the parts kept from the image it replaces are left out. My output entries (each a path relative to the installation and its kind) are read by the copy ({{gtClass:GtLCopyEntriesAction}}) and by the links ({{gtClass:GtLLinkSharedEntriesAction}}), so all three steps act on one decision. My persisted type is installation.planCopy.
"
Class {
	#name : 'GtLPlanCopyAction',
	#superclass : 'GtLImageSourceAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLPlanCopyAction class >> hostIntent [
	^ #copyWithLinks
]

{ #category : 'declaring' }
GtLPlanCopyAction class >> jsonType [
	^ 'installation.planCopy'
]

{ #category : 'declaring' }
GtLPlanCopyAction class >> outputs [
	^ #('entries')
]

{ #category : 'accessing' }
GtLPlanCopyAction >> intent [
	^ 'decides which entries of the installation are copied and which are linked'
]

{ #category : 'running' }
GtLPlanCopyAction >> performIn: aContext [
	| theEntries |
	theEntries := self imageSource
			planCopyFor: (self workSessionIn: aContext)
			step: aContext.
	aContext
		output: 'entries'
		put: (theEntries
				collect: [ :each | 
					Dictionary new
						at: 'relativePath' put: each relativePath;
						at: 'kind' put: each kind asString;
						yourself ]) asArray
]
