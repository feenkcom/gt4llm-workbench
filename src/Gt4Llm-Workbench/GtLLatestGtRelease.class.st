"
I know the latest release of GT, the one a workbench offers for a new agent image, and look it up on GitHub in the background.

- {{gtMethod:GtLLatestGtRelease>>#tag}} answers at once the last tag fetched, however old, or nil before a look-up succeeded: what to take then is the rule of a {{gtClass:GtLReleaseChoice}} ({{gtMethod:GtLReleaseChoice>>#resolveIn:do:}}). It never waits and never looks up.
- {{gtMethod:GtLLatestGtRelease>>#refreshIfDue}} starts a look-up when one is due and none runs, as background work of the workbench system's scheduler, and returns at once. The next one is due an hour after a success ({{gtMethod:GtLLatestGtRelease class>>#timeToKeepATag}}) and five minutes after a failure ({{gtMethod:GtLLatestGtRelease class>>#timeToRetryAfterAFailure}}).
- A look-up reads where GitHub's page of the latest release redirects to, through the host's files service, which takes curl or, on a Linux without it, wget, by the one rule of the downloads ({{gtMethod:GtLLatestGtRelease>>#lookUpCommand}}, {{gtMethod:GtLLinuxFiles>>#wgetWhereCurlIsMissingFor:}}); GitHub's API would answer only a limited number of requests. I take only a tag of the shape v1.2.3 ({{gtMethod:GtLLatestGtRelease>>#tagOfRedirect:}}).
- A failure never reaches the caller, also when the look-up could not start or was stopped. My tag stays, and {{gtMethod:GtLLatestGtRelease>>#failure}} says why.
- Every look-up ends in one place ({{gtMethod:GtLLatestGtRelease>>#end:noting:}}), where my announcer announces {{gtClass:GtLLatestGtReleaseLookedUp}} once, with or without success, in the process that ended it.

The workbench system holds me ({{gtMethod:GtLWorkbenchSystem>>#latestGtRelease}}); I ask it for its clock, scheduler and host each time, so an example that replaces one of them drives me.
"
Class {
	#name : 'GtLLatestGtRelease',
	#superclass : 'Object',
	#instVars : [
		'system',
		'announcer',
		'mutex',
		'currentRefresh',
		'fetchedTag',
		'fetchedAt',
		'failure',
		'nextRefreshAt'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'constants' }
GtLLatestGtRelease class >> releasesUrl [
	^ 'https://github.com/feenkcom/gtoolkit/releases/'
]

{ #category : 'instance creation' }
GtLLatestGtRelease class >> system: aWorkbenchSystem [
	^ self new setSystem: aWorkbenchSystem
]

{ #category : 'constants' }
GtLLatestGtRelease class >> timeToKeepATag [
	"How long a fetched tag is the latest release before the next look-up is due."

	^ 1 hour
]

{ #category : 'constants' }
GtLLatestGtRelease class >> timeToRetryAfterAFailure [
	"Long enough that a form opened again and again without a network does not look up each time, short enough that a network that came back is noticed soon."

	^ 5 minutes
]

{ #category : 'accessing' }
GtLLatestGtRelease >> announcer [
	^ announcer
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> end: aRefresh noting: aBlock [
	"The one end of every look-up: aBlock notes its result, then the end is announced, once. A look-up that ended already, or that an image start put aside (forgetRefresh), notes and announces nothing. The error of a listener is kept beside the result."

	| aPreviousTag isMine |
	aPreviousTag := self tag.
	isMine := mutex
			critical: [ currentRefresh == aRefresh
					and: [ aBlock ensure: [ currentRefresh := nil ].
						true ] ].
	isMine ifFalse: [ ^ self ].
	[ announcer
		announce: (GtLLatestGtReleaseLookedUp from: aPreviousTag to: self tag) ]
		on: Error
		do: [ :anError | 
			failure := (failure ifNil: [ '' ] ifNotNil: [ :aString | aString , '; ' ])
					, 'after the look-up: ' , anError messageText asString ]
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> endStopped: aRefresh [
	self
		end: aRefresh
		noting: [ self noteFailure: 'the look-up was stopped before its end' ]
]

{ #category : 'accessing' }
GtLLatestGtRelease >> failure [
	"Why the last look-up failed, as text; nil when it did not."

	^ failure
]

{ #category : 'fetching' }
GtLLatestGtRelease >> fetchTag [
	"Only the calling process waits. The fetching program gives up after 5 seconds; the longer timeout stops one that does not end."

	| aResult |
	aResult := system host processes
			runCapturing: self lookUpCommand
			timeout: 10 seconds.
	aResult ifNil: [ ^ self error: 'the look-up did not end within 10 seconds' ].
	^ self tagOfRedirect: (system host files redirectOf: aResult)
]

{ #category : 'accessing' }
GtLLatestGtRelease >> fetchedAt [
	^ fetchedAt
]

{ #category : 'accessing' }
GtLLatestGtRelease >> fetchedTag [
	^ fetchedTag
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> forgetRefresh [
	"A snapshot may bring back a look-up whose process ended with the VM that ran it; it must not keep the next one from starting. The tag stays."

	mutex critical: [ currentRefresh := nil ]
]

{ #category : 'views' }
GtLLatestGtRelease >> gtReleaseFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Latest release';
		priority: 5;
		question: 'Which GT release does the workbench take for the latest, where is that known from and since when, and why did the last look-up fail?';
		items: [ {'Tag' -> (self tag ifNil: [ 'unknown' ]).
				'Known from' -> self sourceText.
				'Fetched'
					-> (fetchedAt ifNil: [ 'never' ] ifNotNil: [ :aTime | self timeTextOf: aTime ]).
				'Last failure' -> (failure ifNil: [ 'none' ]).
				'Next look-up' -> self nextRefreshText} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ];
		updateWhen: GtLLatestGtReleaseLookedUp in: [ self announcer ]
]

{ #category : 'testing' }
GtLLatestGtRelease >> isRefreshDue [
	^ nextRefreshAt isNil or: [ system now >= nextRefreshAt ]
]

{ #category : 'testing' }
GtLLatestGtRelease >> isRefreshing [
	^ currentRefresh notNil
]

{ #category : 'fetching' }
GtLLatestGtRelease >> lookUpCommand [
	"The page of the latest release redirects to the page of its tag; the host's files service prints where, without following it, with curl or, on a Linux without it, wget (GtLLinuxFiles>>#wgetWhereCurlIsMissingFor:), as the downloads do."

	^ system host files redirectCommandOf: self class releasesUrl , 'latest'
]

{ #category : 'views' }
GtLLatestGtRelease >> nextRefreshText [
	self isRefreshing ifTrue: [ ^ 'running now' ].
	self isRefreshDue ifTrue: [ ^ 'due, when next asked for' ].
	^ nextRefreshAt
		ifNil: [ 'none' ]
		ifNotNil: [ :aTime | 'when asked for after ' , (self timeTextOf: aTime) ]
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> noteFailure: aString [
	failure := aString.
	nextRefreshAt := system now + self class timeToRetryAfterAFailure
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> noteFetched: aTag [
	fetchedAt := system now.
	fetchedTag := aTag.
	failure := nil.
	nextRefreshAt := fetchedAt + self class timeToKeepATag
]

{ #category : 'printing' }
GtLLatestGtRelease >> printOn: aStream [
	aStream
		nextPutAll: 'latest GT release: ';
		nextPutAll: (self tag ifNil: [ 'unknown' ])
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> refreshIfDue [
	"Starts a look-up as background work of the system's scheduler when one is due and none runs, and returns at once. The process that sets currentRefresh runs the only look-up; one that cannot start has ended too."

	| aRefresh |
	aRefresh := mutex
			critical: [ (self isRefreshing or: [ self isRefreshDue not ])
					ifTrue: [ nil ]
					ifFalse: [ currentRefresh := Object new ] ].
	aRefresh ifNil: [ ^ self ].
	[ [ system scheduler
		promiseOf: [ self run: aRefresh ]
		named: 'GtL look-up of the latest GT release' ]
		on: Error
		do: [ :anError | 
			self
				end: aRefresh
				noting: [ self
						noteFailure: 'the look-up could not start: ' , anError messageText asString ] ] ]
		ifCurtailed: [ self endStopped: aRefresh ]
]

{ #category : 'refreshing' }
GtLLatestGtRelease >> run: aRefresh [
	"In the background process, which may be terminated."

	[ | aTag aFailure |
	aTag := [ self fetchTag ]
			on: Error
			do: [ :anError | 
				aFailure := anError messageText asString.
				anError return: nil ].
	self
		end: aRefresh
		noting: [ aFailure
				ifNil: [ self noteFetched: aTag ]
				ifNotNil: [ self noteFailure: aFailure ] ] ]
		ifCurtailed: [ self endStopped: aRefresh ]
]

{ #category : 'initialization' }
GtLLatestGtRelease >> setSystem: aWorkbenchSystem [
	system := aWorkbenchSystem.
	announcer := Announcer new.
	mutex := Mutex new
]

{ #category : 'views' }
GtLLatestGtRelease >> sourceText [
	^ fetchedTag
		ifNil: [ 'not known: no look-up succeeded yet' ]
		ifNotNil: [ 'the latest release on GitHub' ]
]

{ #category : 'accessing' }
GtLLatestGtRelease >> system [
	^ system
]

{ #category : 'accessing' }
GtLLatestGtRelease >> tag [
	"The tag the last successful look-up found, or nil; it never waits and never looks up (refreshIfDue does). While it is nil, a choice of the latest release takes this workbench image's (GtLReleaseChoice>>#resolveIn:do:)."

	^ fetchedTag
]

{ #category : 'fetching' }
GtLLatestGtRelease >> tagOfRedirect: aUrl [
	"A tag of exactly the shape v1.2.3: GtLReleaseImageSource class>>#versionNumbersOfTag: reads others too, such as v1 or v1..2, which name no release."

	| aPrefix aTag |
	aPrefix := self class releasesUrl , 'tag/'.
	aTag := (aUrl beginsWith: aPrefix)
			ifTrue: [ aUrl allButFirst: aPrefix size ]
			ifFalse: [ '' ].
	(aTag matchesRegex: 'v\d+\.\d+\.\d+')
		ifFalse: [ ^ self
				error: 'the page of the latest release leads to no release tag: '
						, (aUrl ifEmpty: [ 'it does not redirect' ]) ].
	^ aTag
]

{ #category : 'views' }
GtLLatestGtRelease >> timeTextOf: aDateAndTime [
	^ aDateAndTime asLocal asDate yyyymmdd , ' '
		, aDateAndTime asLocal asTime print24
]
