/*/{Protheus.doc} MT920IT
            PE - MT920IT - Customiza a gravação dos Itens da Nota Fiscal de Saída (MATA920)
            
@author     Luiz Junior
@since      27/11/2025
@version    12.1.2410
@type       User function
@TDN        https://tdn-homolog.totvs.com/pages/releaseview.action?pageId=705435169
/*/
User Function MT920IT()

    /*
	Chamado 000472 - O Tratamento Incluido, quando for Noota Fiscal manual não deve 
    seguir o fluxo de validação.
	*/
	If !FWIsInCallStack('MATA920') 
        AtuNumSeri()
    EndIf

Return
/*/{Protheus.doc} AtuNumSeri
        
            Pega o número da serie da tag de produtos e atualizar respectivo campo na SD2.

@author     Luiz Junior
@since      27/11/2025
@version    12.1.2410
@type       User function
@
/*/
Static Function AtuNumSeri()
    Local aArray    as array

    aArray          := StrTokArr(ONF:_INFNFE:_DET:_PROD:_XPROD:TEXT, " ")

    SD2->D2_NUMSERI := aArray[2]

Return(.t.)
