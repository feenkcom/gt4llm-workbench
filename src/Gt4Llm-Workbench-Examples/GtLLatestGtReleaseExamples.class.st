"
I test how the workbench looks up the latest GT release ({{gtClass:GtLLatestGtRelease}}), without a network.

- A look-up finds the tag the release page redirects to, keeps it for an hour, and refuses a redirect to anything but a release tag.
- A failed look-up keeps the last tag; without one there is none ({{gtMethod:GtLLatestGtReleaseExamples>>#withoutASuccessfulLookUpThereIsNoTag}}). The next look-up waits five minutes.
- Requests never wait: several at once start one look-up, and its end is announced.
- A look-up saved in a snapshot does not hold back the started image, and a host that runs no commands leaves a failure.

The fixture ({{gtMethod:GtLLatestGtReleaseExamples>>#releaseLeadingTo:on:}}) runs the real look-up on a fake system: the fake processes ({{gtClass:GtLFakeWorkbenchProcesses}}) play curl, the clock moves only when told, and a {{gtClass:GtLDeferringScheduler}} holds a look-up back while an example looks at it.

{{gtExample:GtLLatestGtReleaseExamples>>#theViewSaysWhereTheTagIsFrom|codeExpanded=false|previewExpanded=true|previewShow=#gtReleaseFor:|previewHeight=200}}
"
Class {
	#name : 'GtLLatestGtReleaseExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aCallerStoppedWhileItStartsALookUpEndsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a caller that is stopped while it starts a look-up leaves none that runs for ever: the look-up is a failed one, announced once'>
	| aRelease theEnds |
	aRelease := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	theEnds := self endsOf: aRelease.
	[ :anExit | 
	aRelease system scheduler: (GtLForkingScheduler new priority: [ anExit value ]).
	aRelease refreshIfDue.
	self assert: false description: 'the caller was not stopped' ] valueWithExit.
	self assert: aRelease isRefreshing not.
	self assert: aRelease failure equals: 'the look-up was stopped before its end'.
	self assert: theEnds size equals: 1.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aFailedCurlSaysWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a curl that fails, as without a network, is a failed look-up that keeps its exit code and its words, whatever it printed'>
	| aRelease |
	aRelease := self
			releaseLeadingTo: [ :aCommand | 
				GtLCommandResult
					exitCode: 6
					output: (self pageOf: 'v1.1.797')
					errorOutput: 'curl: (6) Could not resolve host: github.com' , String lf ].
	aRelease refreshIfDue.
	self assert: aRelease fetchedTag isNil.
	self
		assert: aRelease failure
		equals: 'curl ended with exit code 6: curl: (6) Could not resolve host: github.com'.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aFailedLookUpKeepsTheLastTag [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up that fails keeps the last tag, though it is old, and says why it failed; the next one is due after five minutes, not at every request'>
	| aRelease |
	aRelease := self aLookUpFindsTheLatestRelease.
	self lead: aRelease system to: #neverEnds.
	aRelease system clock advance: 2 hours.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: aRelease fetchedAt equals: GtLFakeClock start.
	self
		assert: aRelease failure
		equals: 'the look-up did not end within 10 seconds'.
	aRelease system clock advance: 4 minutes.
	aRelease refreshIfDue.
	self assert: (self lookUpsOf: aRelease system) equals: 2.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aFailedWgetSaysWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a wget that fails without a redirect, as without a network, is a failed look-up that keeps its exit code and its last words'>
	| aRelease |
	aRelease := self
			releaseLeadingTo: [ :theCommand | 
				GtLCommandResult
					exitCode: 4
					output: ''
					errorOutput: 'Resolving github.com... failed: Name or service not known.'
							, String lf , 'wget: unable to resolve host address ''github.com'''
							, String lf ].
	aRelease system host withoutProgram: '/usr/bin/curl'.
	aRelease refreshIfDue.
	self assert: aRelease fetchedTag isNil.
	self
		assert: aRelease failure
		equals: 'wget ended with exit code 4: wget: unable to resolve host address ''github.com'''.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aFailingListenerDoesNotFailTheLookUp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 an error of a listener to the end of a look-up reaches neither the caller nor the tag that was found, and is kept as the failure, beside that of a look-up that could not start'>
	| aRelease |
	aRelease := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	aRelease announcer
		when: GtLLatestGtReleaseLookedUp
		do: [ :anAnnouncement | self error: 'the listener failed' ]
		for: self.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: aRelease isRefreshing not.
	self assert: aRelease failure equals: 'after the look-up: the listener failed'.
	aRelease system
		scheduler: (GtLForkingScheduler new priority: [ Error signal: 'no priority' ]).
	aRelease system clock advance: 1 hour.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: aRelease isRefreshing not.
	self
		assert: aRelease failure
		equals: 'the look-up could not start: no priority; after the look-up: the listener failed'.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aFetchedTagIsKeptForAnHour [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 within an hour of a successful look-up the latest GT release is not looked up again'>
	| aRelease |
	aRelease := self aLookUpFindsTheLatestRelease.
	self lead: aRelease system to: (self pageOf: 'v1.1.798').
	aRelease system clock advance: 59 minutes.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: (self lookUpsOf: aRelease system) equals: 1.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aForgottenLookUpThatIsTerminatedNotesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up that an image start put aside notes and announces nothing when its process is terminated later'>
	| aRelease theEnds |
	aRelease := self releaseLeadingTo: ''.
	theEnds := self endsOf: aRelease.
	self
		whileALookUpOf: aRelease
		runsDo: [ :aProcess | aRelease system resetAfterImageStart ].
	self assert: aRelease failure isNil.
	self assert: aRelease isRefreshDue.
	self assert: theEnds isEmpty.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aHostThatRunsNoCommandsLeavesAFailure [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 on macOS and Linux the latest GT release is looked up; Windows, whose host runs no command yet, refuses, which is a failed look-up and no error of the caller'>
	| aWindowsRelease |
	{GtLHost named: 'MacOS' architecture: 'aarch64'.
		GtLHost named: 'Linux' architecture: 'x86_64'}
		do: [ :each | 
			self
				assert: ((self releaseLeadingTo: (self pageOf: 'v1.1.797') on: each)
						refreshIfDue;
						tag)
				equals: 'v1.1.797' ].
	aWindowsRelease := self
			releaseLeadingTo: (self pageOf: 'v1.1.797')
			on: GtLHost windows.
	aWindowsRelease refreshIfDue.
	self assert: aWindowsRelease tag isNil.
	self assert: (aWindowsRelease failure includesSubstring: 'Windows').
	^ aWindowsRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aLinuxWithoutCurlLooksUpWithWget [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 on a Linux without curl the look-up of the latest release takes wget, as the downloads do, and reads the redirect from its Location header without following it'>
	| aRelease aCommand |
	aRelease := self
			releaseLeadingTo: [ :theCommand | 
				GtLCommandResult
					exitCode: 8
					output: ''
					errorOutput: (String lf
							join: {'Spider mode enabled. Check if remote file exists.'.
									'  HTTP/1.1 302 Found'.
									'  Location: ' , (self pageOf: 'v1.1.797').
									'Location: ' , (self pageOf: 'v1.1.797') , ' [following]'.
									'0 redirections exceeded.'}) ].
	aRelease system host withoutProgram: '/usr/bin/curl'.
	aRelease refreshIfDue.
	self assert: aRelease failure isNil.
	self assert: aRelease fetchedTag equals: 'v1.1.797'.
	aCommand := aRelease system host processes commands last.
	self assert: aCommand executable equals: '/usr/bin/wget'.
	self assert: (aCommand arguments includes: '--max-redirect=0').
	self
		assert: aCommand arguments last
		equals: 'https://github.com/feenkcom/gtoolkit/releases/latest'.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aLookUpAfterAFailureFindsTheNewTag [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 five minutes after a failed look-up the next one runs, and its success takes the failure away'>
	| aRelease |
	aRelease := self aFailedLookUpKeepsTheLastTag.
	self lead: aRelease system to: (self pageOf: 'v1.1.798').
	aRelease system clock advance: 1 minute.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.798'.
	self assert: aRelease failure isNil.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aLookUpFindsTheLatestRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the latest GT release is the tag that the page of the latest release on GitHub redirects to; asking for the tag looks nothing up'>
	| aRelease |
	aRelease := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	self assert: aRelease tag isNil.
	self assert: (self lookUpsOf: aRelease system) equals: 0.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: aRelease fetchedAt equals: GtLFakeClock start.
	self assert: aRelease failure isNil.
	self assert: aRelease isRefreshing not.
	self assert: (self lookUpsOf: aRelease system) equals: 1.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aLookUpThatCannotStartIsAFailedOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up whose background process cannot be started raises nothing in the caller: it is a failed look-up, announced once, and the next one after five minutes runs'>
	| aRelease theEnds |
	aRelease := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	theEnds := self endsOf: aRelease.
	aRelease system
		scheduler: (GtLForkingScheduler new priority: [ Error signal: 'no priority' ]).
	aRelease refreshIfDue.
	self assert: aRelease isRefreshing not.
	self
		assert: aRelease failure
		equals: 'the look-up could not start: no priority'.
	self assert: aRelease tag isNil.
	self assert: theEnds size equals: 1.
	aRelease system scheduler: GtLInlineScheduler new.
	aRelease refreshIfDue.
	self assert: theEnds size equals: 1.
	aRelease system clock advance: 5 minutes.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: aRelease failure isNil.
	self assert: theEnds size equals: 2.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aRedirectToNoReleaseTagIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 only a redirect to a release page of feenkcom/gtoolkit with a tag of a v and three numbers joined by dots gives the latest GT release'>
	| theReleases |
	theReleases := {''.
			'https://github.com/login'.
			'https://github.com/feenkcom/gtoolkit/releases'.
			'https://example.com/feenkcom/gtoolkit/releases/tag/v1.1.797'}
			, (#('' 'nightly' 'v1.1.797-rc1' 'v1.1.797/../v1' 'v1' '797' '1.1.797' 'v1..797' 'v.1.' 'v1.1.797.' 'v1.1' 'v1.1.797.1')
					collect: [ :each | self pageOf: each ])
			collect: [ :each | (self releaseLeadingTo: each) refreshIfDue ].
	theReleases
		do: [ :each | 
			self assert: each fetchedTag isNil.
			self assert: each tag isNil.
			self
				assert: (each failure
						beginsWith: 'the page of the latest release leads to no release tag: ') ].
	self
		assert: theReleases first failure
		equals: 'the page of the latest release leads to no release tag: it does not redirect'.
	^ theReleases
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> aTerminatedLookUpIsAFailedOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up whose process is terminated is a failed one: it is announced once, so that no listener waits for ever, and the next one after five minutes runs'>
	| aRelease theEnds |
	aRelease := self releaseLeadingTo: ''.
	theEnds := self endsOf: aRelease.
	self
		whileALookUpOf: aRelease
		runsDo: [ :aProcess | 
			self assert: aRelease isRefreshing.
			self assert: theEnds isEmpty ].
	self assert: aRelease isRefreshing not.
	self assert: aRelease failure equals: 'the look-up was stopped before its end'.
	self assert: aRelease tag isNil.
	self assert: theEnds size equals: 1.
	self assert: theEnds first isNewTag not.
	aRelease system scheduler: GtLInlineScheduler new.
	self lead: aRelease system to: (self pageOf: 'v1.1.797').
	aRelease system clock advance: 5 minutes.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> anExpiredTagIsLookedUpAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 an hour after a successful look-up the next one is due; until it ends the old tag is answered'>
	| aRelease aScheduler |
	aRelease := self aLookUpFindsTheLatestRelease.
	aScheduler := GtLDeferringScheduler new.
	aRelease system scheduler: aScheduler.
	self lead: aRelease system to: (self pageOf: 'v1.1.798').
	aRelease system clock advance: 1 hour.
	aRelease refreshIfDue.
	self assert: aRelease isRefreshing.
	self assert: aRelease tag equals: 'v1.1.797'.
	aScheduler runPending.
	self assert: aRelease tag equals: 'v1.1.798'.
	self assert: aRelease fetchedAt equals: GtLFakeClock start + 1 hour.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> anImageStartForgetsTheLookUpOfTheSnapshot [
	"The look-up that ran when the image was saved may come back without an end, or end late."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up of the latest GT release that ran when the workbench image was saved does not keep the started image from its own, and notes and announces nothing in it'>
	| aRelease aScheduler aLate theEnds |
	aRelease := self releaseLeadingTo: #neverEnds.
	theEnds := self endsOf: aRelease.
	aScheduler := GtLDeferringScheduler new.
	aRelease system scheduler: aScheduler.
	aRelease refreshIfDue.
	aLate := aScheduler pendingBlocks removeFirst.
	aRelease system resetAfterImageStart.
	self assert: aRelease isRefreshing not.
	aRelease refreshIfDue.
	self assert: aRelease isRefreshing.
	aLate value.
	self assert: aRelease isRefreshing.
	self assert: aRelease failure isNil.
	self assert: theEnds isEmpty.
	self lead: aRelease system to: (self pageOf: 'v1.1.797').
	aScheduler runPending.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: aRelease isRefreshing not.
	self assert: theEnds size equals: 1.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> curlPrintsTheRedirectWithoutFollowingIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the look-up asks curl for the redirect of the page of the latest release, which it does not follow, and for an end within five seconds'>
	| aRelease aCommand theArguments argumentAfter |
	aRelease := self aLookUpFindsTheLatestRelease.
	aCommand := aRelease system host processes commands last.
	theArguments := aCommand arguments.
	argumentAfter := [ :anOption | theArguments after: anOption ].
	self assert: (aCommand executable endsWith: 'curl').
	self
		assert: theArguments last
		equals: 'https://github.com/feenkcom/gtoolkit/releases/latest'.
	self assert: (argumentAfter value: '--write-out') equals: '%{redirect_url}'.
	self assert: (argumentAfter value: '--max-time') equals: '5'.
	self assert: (theArguments includes: '--fail').
	self assert: (theArguments includesAny: #('-L' '--location')) not.
	^ aCommand
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> endsOf: aRelease [
	"The ends of its look-ups announced from now on."

	| theEnds |
	theEnds := OrderedCollection new.
	aRelease announcer
		when: GtLLatestGtReleaseLookedUp
		do: [ :anAnnouncement | theEnds add: anAnnouncement ]
		for: self.
	^ theEnds
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> lead: aSystem to: aUrl [
	"#neverEnds instead of a URL plays a network that does not answer, a block plays curl itself."

	aSystem host processes
		answer: aUrl
		toShortCommandsIncluding: 'gtoolkit/releases/latest'
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> lookUpsOf: aSystem [
	"How often the system asked GitHub."

	^ aSystem host processes commands
		count: [ :each | 
			each arguments
				anySatisfy: [ :anArgument | anArgument includesSubstring: 'github.com' ] ]
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> pageOf: aTag [
	^ 'https://github.com/feenkcom/gtoolkit/releases/tag/' , aTag
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> releaseLeadingTo: aUrl [
	^ self
		releaseLeadingTo: aUrl
		on: (GtLHost named: 'Linux' architecture: 'x86_64')
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> releaseLeadingTo: aUrl on: aHost [
	"The latest release as the workbench image looks it up, on a fake system whose fake processes play curl: the page of the latest release redirects to aUrl. The workbench image runs GT v1.1.796."

	| aSystem aRelease |
	aSystem := GtLWorkbenchExamples new
			fakeEnvironmentWithHome: FileSystem memory / 'home'
			on: aHost.
	aSystem
		workbenchImageGtBase: (GtLWorkbenchImageGtBase version: 'v1.1.796' shipsTheWorkbench: false).
	aRelease := GtLLatestGtRelease system: aSystem.
	aSystem latestGtRelease: aRelease.
	self lead: aSystem to: aUrl.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> severalRequestsLookUpOnce [
	"The requests come from several processes; the look-up waits in the scheduler until all of them returned."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 requests that come while the latest GT release is being looked up start no second look-up, and none waits for its end'>
	| aRelease aScheduler allReturned |
	aRelease := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	aScheduler := GtLDeferringScheduler new.
	aRelease system scheduler: aScheduler.
	allReturned := Semaphore new.
	5
		timesRepeat: [ [ [ aRelease refreshIfDue ] ensure: [ allReturned signal ] ]
				forkAt: Processor activePriority
				named: 'GtL example request of the latest release' ].
	5 timesRepeat: [ self assert: (allReturned waitTimeoutSeconds: 10) not ].
	self assert: aScheduler processNames size equals: 1.
	self assert: aRelease isRefreshing.
	self assert: aRelease tag isNil.
	aScheduler runPending.
	aRelease refreshIfDue.
	self assert: aRelease tag equals: 'v1.1.797'.
	self assert: (self lookUpsOf: aRelease system) equals: 1.
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> theEndOfALookUpIsAnnounced [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the end of each look-up of the latest GT release is announced, and says whether the tag is a new one'>
	| aRelease theEnds |
	aRelease := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	theEnds := OrderedCollection new.
	aRelease announcer
		when: GtLLatestGtReleaseLookedUp
		do: [ :anAnnouncement | 
			self assert: aRelease isRefreshing not.
			theEnds
				add: {anAnnouncement previousTag.
						anAnnouncement tag.
						anAnnouncement isNewTag} ]
		for: self.
	aRelease refreshIfDue.
	aRelease system clock advance: 1 hour.
	aRelease refreshIfDue.
	self lead: aRelease system to: #neverEnds.
	aRelease system clock advance: 1 hour.
	aRelease refreshIfDue.
	self
		assert: theEnds asArray
		equals: #(#(nil 'v1.1.797' true) #('v1.1.797' 'v1.1.797' false) #('v1.1.797' 'v1.1.797' false)).
	^ aRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> theExamplesSystemHasAFixedRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the workbench of the examples has a fixed latest GT release and never looks it up'>
	| aSystem |
	aSystem := GtLWorkbenchExamples new memoryWorkbench system.
	aSystem clock advance: 1 day.
	aSystem latestGtRelease refreshIfDue.
	self
		assert: aSystem latestGtRelease tag
		equals: GtLFakeLatestGtRelease fixedTag.
	self assert: (self lookUpsOf: aSystem) equals: 0.
	^ aSystem latestGtRelease
]

{ #category : 'examples' }
GtLLatestGtReleaseExamples >> theViewSaysWhereTheTagIsFrom [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the view of the latest GT release shows the tag, where it is known from, when it was fetched, the last failure and when the next look-up is due'>
	| aFetched aNotYet |
	aFetched := self aFailedLookUpKeepsTheLastTag.
	self
		assert: (self valuesShownOf: aFetched)
		equals: #('v1.1.797' 'the latest release on GitHub' '2026-12-02 10:00:00' 'the look-up did not end within 10 seconds' 'when asked for after 2026-12-02 12:05:00').
	aNotYet := self releaseLeadingTo: (self pageOf: 'v1.1.797').
	self
		assert: (self valuesShownOf: aNotYet)
		equals: #('unknown' 'not known: no look-up succeeded yet' 'never' 'none' 'due, when next asked for').
	^ aFetched
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> valuesShownOf: aRelease [
	^ ((aRelease gtReleaseFor: GtPhlowEmptyView new) itemsProviderComputation value
		collect: [ :each | each value ]) asArray
]

{ #category : 'fixtures' }
GtLLatestGtReleaseExamples >> whileALookUpOf: aRelease runsDo: aBlock [
	"aBlock gets the process of a look-up whose curl does not end; it is terminated, and its unwinding over, when I return."

	| aScheduler hasStarted aProcess |
	aScheduler := GtLErrorRecordingScheduler new.
	aRelease system scheduler: aScheduler.
	hasStarted := Semaphore new.
	self
		lead: aRelease system
		to: [ :aCommand | 
			hasStarted signal.
			Semaphore new wait ].
	aRelease refreshIfDue.
	aProcess := aScheduler processes last.
	[ self assert: (hasStarted waitTimeoutSeconds: 10) not.
	aBlock value: aProcess ] ensure: [ GtLProcessTerminator terminate: aProcess ].
	self assert: aProcess isTerminated.
	self assert: aScheduler errorRecorder errors isEmpty
]

{ #category : 'examples - tag' }
GtLLatestGtReleaseExamples >> withoutASuccessfulLookUpThereIsNoTag [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 while no look-up succeeded the latest GT release is not known: there is no tag, never an invented one nor the workbench image''s, which a release choice takes in its place (GtLReleaseChoice)'>
	| aRelease |
	aRelease := self releaseLeadingTo: #neverEnds.
	aRelease refreshIfDue.
	self assert: aRelease tag isNil.
	self assert: aRelease fetchedTag isNil.
	self assert: aRelease failure notNil.
	self assert: aRelease printString equals: 'latest GT release: unknown'.
	^ aRelease
]
