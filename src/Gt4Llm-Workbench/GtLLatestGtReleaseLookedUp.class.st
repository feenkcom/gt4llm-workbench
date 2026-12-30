"
I am the announcement that a look-up of the latest GT release ended, with success or not.

I am announced once per look-up on the announcer of the {{gtClass:GtLLatestGtRelease}} that looked it up: in the background process that did, or in the caller's when the look-up could not start. I carry the tag it answered before the look-up and the one it answers now; {{gtMethod:GtLLatestGtReleaseLookedUp>>#isNewTag}} says whether they differ, so that a subscriber that only shows the tag ignores the other ends.
"
Class {
	#name : 'GtLLatestGtReleaseLookedUp',
	#superclass : 'Announcement',
	#instVars : [
		'previousTag',
		'tag'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLLatestGtReleaseLookedUp class >> from: aPreviousTagOrNil to: aTagOrNil [
	^ self new setPreviousTag: aPreviousTagOrNil tag: aTagOrNil
]

{ #category : 'testing' }
GtLLatestGtReleaseLookedUp >> isNewTag [
	^ tag ~= previousTag
]

{ #category : 'accessing' }
GtLLatestGtReleaseLookedUp >> previousTag [
	^ previousTag
]

{ #category : 'initialization' }
GtLLatestGtReleaseLookedUp >> setPreviousTag: aPreviousTagOrNil tag: aTagOrNil [
	previousTag := aPreviousTagOrNil.
	tag := aTagOrNil
]

{ #category : 'accessing' }
GtLLatestGtReleaseLookedUp >> tag [
	^ tag
]
