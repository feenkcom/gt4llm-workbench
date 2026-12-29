"
I am the editor of one setting ({{gtClass:GtLWorkbenchSetting}}) in the workbench's Settings view ({{gtMethod:GtLWorkbench>>#gtSettingsFor:}}): its value as text and Set.

Set changes the setting through {{gtMethod:GtLWorkbench>>#change:to:}}, an operation of the workbench that writes settings.json, and never waits for it in the UI process: I show that it applies, then its outcome once it ended ({{gtMethod:GtLSettingEditorElement>>#showEndOf:}}, through the operation's whenEnded:, shown in the UI process); when the change is refused (a malformed value, or a workbench image that may not write) or fails, I show the reason in red. A value of settings.json that was refused when it was read shows its reason too. {{gtMethod:GtLSettingEditorElement class>>#setting:workbench:}} builds the editor the setting's type asks for (a subclass such as {{gtClass:GtLSetupTypesEditorElement}}), and {{gtMethod:GtLSettingEditorElement class>>#labelCellFor:}} builds the view's left cell: the label, the description and a link to the setting's reference page.
"
Class {
	#name : 'GtLSettingEditorElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'setting',
		'workbench',
		'editor',
		'reasonLabel'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLSettingEditorElement class >> labelCellFor: aSetting [
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		padding: (BlInsets top: 4 bottom: 4);
		addChild: (BrLabel new
				aptitude: BrGlamorousLabelAptitude new;
				text: aSetting label);
		addChild: (BrEditor new
				aptitude: BrGlamorousRegularEditorAptitude new;
				beReadOnlyWithoutSelection;
				hMatchParent;
				vFitContent;
				id: ('description-' , aSetting key) asSymbol;
				text: (aSetting description asRopedText
						foreground: GtLTextStyles hintColor;
						fontSize: 11));
		addChildren: (aSetting referencePageTitle
				ifNil: [ #() ]
				ifNotNil: [ {self referenceLinkFor: aSetting} ]);
		yourself
]

{ #category : 'instance creation' }
GtLSettingEditorElement class >> referenceLinkFor: aSetting [
	"A link to the setting's reference page, in the font of the description; the page opens beside the Settings view."

	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: 11;
				foreground: BrGlamorousColors linkColor);
		id: ('reference-' , aSetting key) asSymbol;
		margin: (BlInsets top: 2);
		text: 'See the page ' , aSetting referencePageTitle;
		when: BlClickEvent
			do: [ :anEvent | 
				anEvent consumed: true.
				aSetting referencePage
					ifNotNil: [ :aPage | anEvent currentTarget phlow spawnObject: aPage ] ];
		yourself
]

{ #category : 'instance creation' }
GtLSettingEditorElement class >> setting: aSetting workbench: aWorkbench [
	^ aSetting type editorElementClass new
		setSetting: aSetting
		workbench: aWorkbench
]

{ #category : 'actions' }
GtLSettingEditorElement >> apply [
	self showEndOf: (workbench change: setting to: editor text asString)
]

{ #category : 'initialization' }
GtLSettingEditorElement >> setSetting: aSetting workbench: aWorkbench [
	setting := aSetting.
	workbench := aWorkbench.
	self
		hMatchParent;
		vFitContent.
	editor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 2);
			hExact: 260;
			vFitContent;
			id: ('setting-' , aSetting key) asSymbol;
			text: (aSetting valueTextIn: aWorkbench settings).
	reasonLabel := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			id: ('refusal-' , aSetting key) asSymbol.
	self showReason: (aWorkbench settingsFile refusedValueOf: aSetting key).
	self
		addChildren: {BrHorizontalPane new
					hMatchParent;
					vFitContent;
					alignCenterLeft;
					cellSpacing: 6;
					addChildren: {editor.
							BrButton new
								aptitude: BrGlamorousButtonWithLabelAptitude new;
								beSmallSize;
								label: 'Set';
								id: ('set-' , aSetting key) asSymbol;
								action: [ self apply ]}.
				reasonLabel}
]

{ #category : 'private' }
GtLSettingEditorElement >> showApplying [
	reasonLabel
		text: ('applying…' asRopedText
				foreground: GtLTextStyles hintColor;
				fontSize: 11);
		visibility: BlVisibility visible
]

{ #category : 'updating' }
GtLSettingEditorElement >> showEndOf: anOperation [
	"A change is an operation that runs in a process of its own: I show that it applies until it ended, then its outcome (GtLOperation>>#reasonUnlessDone), shown in the UI process; I never wait for it."

	anOperation isEndSettled
		ifTrue: [ ^ self showReason: anOperation reasonUnlessDone ].
	self showApplying.
	anOperation
		whenEnded: [ :anEnded | 
			self
				enqueueTask: (BlTaskAction new action: [ self showReason: anEnded reasonUnlessDone ]) ]
]

{ #category : 'private' }
GtLSettingEditorElement >> showReason: aStringOrNil [
	"The reason wraps: a refused value of settings.json is explained in a sentence."

	reasonLabel
		text: ((aStringOrNil ifNil: [ '' ]) asRopedText
				foreground: Color red;
				fontSize: 11);
		visibility: (aStringOrNil ifNil: [ BlVisibility gone ] ifNotNil: [ BlVisibility visible ])
]
