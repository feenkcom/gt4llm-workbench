Extension { #name : 'GtHomeMultiCardGetStartedSection' }

{ #category : '*Gt4Llm-Workbench' }
GtHomeMultiCardGetStartedSection >> gtLWorkbenchCard [
	<gtSectionCard>
	| anEnablement |
	anEnablement := GtLWorkbenchActivation enablement.
	anEnablement offersTheWorkbench ifFalse: [ ^ GtLAbsentHomeCard new ].
	^ GtHomeCard explicit
		priority: 60;
		stencil: [ self gtLWorkbenchCardActivating: [ anEnablement activatedWorkbench ] ]
]

{ #category : '*Gt4Llm-Workbench' }
GtHomeMultiCardGetStartedSection >> gtLWorkbenchCardActivating: aBlock [
	"The Work sessions card, dressed as the Chat card is (gtLlmCard); aBlock answers the activated workbench."

	^ (GtLWorkbenchHomeCardElement newInHomeActivating: aBlock)
		addAptitude: BrShadowAptitude new;
		addAptitude: (GtPhlowBrowseDefinitionAptitude new
				definition: [ GtHomeMultiCardGetStartedSection >> #gtLWorkbenchCard ]);
		hExact: 350;
		vExact: 400;
		margin: (BlInsets
				top: self spaceGap
				left: 2 * self spaceGap
				bottom: 2 * self spaceGap
				right: 2 * self spaceGap);
		yourself
]
