"
I am the step of a copy of an installation that links the entries the copy plan shares with the source, such as a package cache, whole or file by file.

I read the entries that the plan step gave ({{gtClass:GtLPlanCopyAction}}) and make their links through the image source ({{gtMethod:GtLCopyInstallationImageSource>>#link:for:step:}}, with {{gtClass:GtLLinkMaker}}). I need the host intent #copyWithLinks. My persisted type is installation.linkSharedEntries.
"
Class {
	#name : 'GtLLinkSharedEntriesAction',
	#superclass : 'GtLImageSourceAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLLinkSharedEntriesAction class >> hostIntent [
	^ #copyWithLinks
]

{ #category : 'declaring' }
GtLLinkSharedEntriesAction class >> jsonType [
	^ 'installation.linkSharedEntries'
]

{ #category : 'instance creation' }
GtLLinkSharedEntriesAction class >> label: aLabel imageSource: anImageSource entries: anOutputReference [
	^ (self label: aLabel imageSource: anImageSource)
		at: #entries put: anOutputReference;
		yourself
]

{ #category : 'declaring' }
GtLLinkSharedEntriesAction class >> parameters [
	^ super parameters , {GtLActionParameter named: #entries kind: #json}
]

{ #category : 'accessing' }
GtLLinkSharedEntriesAction >> intent [
	^ 'links the shared entries to the source installation'
]

{ #category : 'running' }
GtLLinkSharedEntriesAction >> performIn: aContext [
	| aSource aWorkSession |
	aSource := self imageSource.
	aWorkSession := self workSessionIn: aContext.
	^ aSource
		link: (aSource
				entriesOf: (self valueOf: #entries in: aContext)
				for: aWorkSession)
		for: aWorkSession
		step: aContext
]
