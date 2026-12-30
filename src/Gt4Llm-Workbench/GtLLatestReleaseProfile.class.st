"
I am a profile whose image is the latest GT release its workbench knows ({{gtMethod:GtLWorkbenchSystem>>#latestGtRelease}}), such as the built-in release profiles.

A profile method has no workbench at hand, so the release source of my template names the running image's own release ({{gtMethod:GtLWorkbenchProfile class>>#defaultReleaseTag}}) until a workbench names its own:
- {{gtMethod:GtLLatestReleaseProfile>>#forWorkbench:}} answers what a workbench offers: myself while my template names its tag, else a copy that does. So its profiles, built in ({{gtMethod:GtLWorkbench>>#builtInProfiles}}) or added ({{gtMethod:GtLWorkbench>>#addedProfiles}}), are other objects only after a new release, and I never change;
- {{gtMethod:GtLLatestReleaseProfile>>#specIn:}} gives a request the tag of its workbench, also when the profile was made for an earlier one;
- {{gtMethod:GtLLatestReleaseProfile>>#giveReleaseTo:}} moves the spec of a request made earlier to my release ({{gtMethod:GtLWorkSessionRequest>>#bringUpToDate}}).

While a workbench knows no release the tag is nil: I may still be the quick start profile ({{gtMethod:GtLLatestReleaseProfile>>#isForQuickStart}}), and a request made from me has the problem that its tag is not resolved.

My template needs a {{gtClass:GtLReleaseImageSource}}; with another image source I follow nothing and am offered as I am. A client profile follows the latest release when its method answers an instance of me; one that names a tag itself is a {{gtClass:GtLWorkbenchProfile}} and keeps that tag.
"
Class {
	#name : 'GtLLatestReleaseProfile',
	#superclass : 'GtLWorkbenchProfile',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLLatestReleaseProfile >> forWorkbench: aWorkbench [
	"Myself while my template names the release aWorkbench knows, or none at all, so that an offered profile stays the same object; else a copy: another workbench may know another release, so I never change."

	(self namesARelease: template) ifFalse: [ ^ self ].
	template imageSource tag = aWorkbench system latestGtRelease tag
		ifTrue: [ ^ self ].
	^ self copy
		setTemplate: (self nameTheReleaseOf: aWorkbench in: template snapshot);
		yourself
]

{ #category : 'accessing' }
GtLLatestReleaseProfile >> giveReleaseTo: aSpec [
	"Only the tag: the other parameters of the source stay as they are."

	((self namesARelease: template) and: [ self namesARelease: aSpec ])
		ifTrue: [ aSpec imageSource tag: template imageSource tag ]
]

{ #category : 'testing' }
GtLLatestReleaseProfile >> isForQuickStart [
	"Also while no release is known: a tag that is not known yet is no choice the user has to make, and without me the quick start would become another kind of profile, such as a local build. The request then says that the tag is not resolved."

	^ template imageSource isQuickToProvision
		and: [ (template problemsFor: nil) asArray
				= (template imageSource problemsFor: nil) asArray ]
]

{ #category : 'private' }
GtLLatestReleaseProfile >> nameTheReleaseOf: aWorkbench in: aSpec [
	(self namesARelease: aSpec)
		ifTrue: [ aSpec imageSource tag: aWorkbench system latestGtRelease tag ].
	^ aSpec
]

{ #category : 'testing' }
GtLLatestReleaseProfile >> namesARelease: aSpec [
	"Not when a client gave me a template with another image source: I then follow nothing and am offered as I am."

	^ aSpec imageSource formChoice = #release
]

{ #category : 'initialization' }
GtLLatestReleaseProfile >> setTemplate: aSpec [
	template := aSpec
]

{ #category : 'accessing' }
GtLLatestReleaseProfile >> specIn: aWorkbench [
	"Names the latest release aWorkbench knows now, which may be newer than my template's."

	^ self nameTheReleaseOf: aWorkbench in: (super specIn: aWorkbench)
]
