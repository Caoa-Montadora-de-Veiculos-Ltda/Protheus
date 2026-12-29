#Include "Protheus.Ch"
#Include "TOTVS.Ch"
#include "fileio.ch"

/*/{Protheus.doc} F0119907
    - Interface de historico das PA's vinculadas a um pedido de compras.
	- Contem as opçoes de incluir um novo PA, visualizar, consultar posição ou excluir.
    @type  Function
    @author Gilvan Reis
    @since 28/07/2025
    @version version
    @see MT120BRW 
/*/
User Function F0119907()

Local cAliasE2    := GetNextAlias()
Local aListBx1    := {}
Local aRecnoSE2RA := {}
Local aRatCTBPC   := {} 
Local aAdtPC      := {}
Local cCondPAdt   := {}
Local oDlgLbx
Local oListBx1
Local oFontPed   := TFont():New("Tahoma",,-16)
Local oFontPedN  := TFont():New("Tahoma",,-18,,.T.)
Local aArea      := SC7->(GetArea())
Local cFilC7     := SC7->C7_FILIAL
Local cPedCmp    := SC7->C7_NUM
Local cCond      := SC7->C7_COND
Local cCodFor    := SC7->C7_FORNECE
Local cLoja      := SC7->C7_LOJA
Local cNomFor    := Alltrim(Posicione("SA2",1,xFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA,"A2_NOME"))
Local lContinua  :=.T.
Local nTotalGr   := 0
Local nSaldoPa   := 0

While lContinua

	lContinua := .F.
	aListBx1  := {}
	nTotalGr  := 0

	CursorWait()

	BeginSQL alias cAliasE2

        SELECT SE2.E2_PREFIXO, 
		       SE2.E2_NUM, 
			   SE2.E2_PARCELA, 
			   SE2.E2_TIPO, 
			   SE2.E2_FORNECE, 
			   SE2.E2_LOJA, 
			   SE2.E2_NOMFOR, 
			   SE2.E2_EMISSAO, 
			   SE2.E2_VENCREA, 
			   SE2.E2_VALOR, 
			   SE2.E2_SALDO, 
			   SE2.E2_HIST,
			   SE2.E2_FILORIG,
			   SE2.R_E_C_N_O_ 

        FROM %Table:SE2% SE2    

        WHERE SE2.%NotDel%   
        AND SE2.E2_FILIAL  = %xFilial:SE2%  
        AND SE2.E2_XPEDCOM = %Exp:cPedCmp% 
		AND SE2.E2_FORNECE = %Exp:cCodFor%   
		AND SE2.E2_LOJA    = %Exp:cLoja%  

		ORDER BY 1,3

    EndSQL

    (cAliasE2)->(DbGoTop())

	While (cAliasE2)->(!EOF())

		aAdd(aListBx1,{	(cAliasE2)->E2_PREFIXO,;
						(cAliasE2)->E2_NUM,;
						(cAliasE2)->E2_PARCELA,;
						(cAliasE2)->E2_TIPO,;
						(cAliasE2)->E2_FORNECE,;
						(cAliasE2)->E2_LOJA,;
						(cAliasE2)->E2_NOMFOR,;
						DTOC(STOD((cAliasE2)->E2_EMISSAO)),;
						DTOC(STOD((cAliasE2)->E2_VENCREA)),;
						Transform((cAliasE2)->E2_VALOR,"@E 99,999,999.99"),;
						Transform((cAliasE2)->E2_SALDO,"@E 99,999,999.99"),;
						(cAliasE2)->E2_HIST,;
						(cAliasE2)->E2_FILORIG,;
						(cAliasE2)->R_E_C_N_O_})							
		nTotalGr += (cAliasE2)->E2_VALOR
		(cAliasE2)->(DbSkip())

	EndDo

	(cAliasE2)->(dbCloseArea())

	//Retorna o saldo disponivel para gerar PA
	nSaldoPa := (U_fRetTotPed(cFilC7,cPedCmp,cCodFor,cLoja) - nTotalGr)
	
	CursorArrow()

	If Len(aListBx1)==0
		aAdd(aListBx1,{	"","","","","","","","","","0","0","","",""})							
	EndIf

		DEFINE MSDIALOG oDlgLbx FROM 0,0 TO 460,995 TITLE "Titulos de Pagamento Antecipado" OF oMainWnd PIXEL

		@ 005, 005 Say "PEDIDO: " + cPedCmp+" | " SIZE 400,010 FONT oFontPedN Pixel Of oDlgLbx COLORS RGB(031,073,125)
		@ 005, 097 Say "FORNECEDOR - " + cNomFor  SIZE 400,010 FONT oFontPed Pixel Of oDlgLbx COLORS RGB(031,073,125)
		@ 017, 097 Say "VALOR TOTAL EM TITULOS DO TIPO PA - "+AllTrim(Transform(nTotalGr,"@E 99,999,999.99"))+" | SALDO PA: "+AllTrim(Transform(nSaldoPa,"@E 99,999,999.99")) Size 400,010 FONT oFontPed Pixel Of oDlgLbx COLORS RGB(031,073,125)
		oListBx1 := TwBrowse():New(30,005,425,190,,{"Prefixo","Numero","Parcela","Tipo","Fronecedor","Loja","Nome","Emissão","Vencimento","Valor","Saldo","Histórico","RECNO"},,oDlgLbx,,,,,,,,,,,,.T.,,.T.,,.F.,,,)
		oListBx1:SetArray(aListBx1)
		oListBx1:bLine:={||{aListBx1[oListBx1:nAt,01],;
							aListBx1[oListBx1:nAt,02],;
							aListBx1[oListBx1:nAt,03],;
							aListBx1[oListBx1:nAt,04],;
							aListBx1[oListBx1:nAt,05],;
							aListBx1[oListBx1:nAt,06],;
							aListBx1[oListBx1:nAt,07],;
							aListBx1[oListBx1:nAt,08],;
							aListBx1[oListBx1:nAt,09],;
							aListBx1[oListBx1:nAt,10],;
							aListBx1[oListBx1:nAt,11],;
							aListBx1[oListBx1:nAt,12],;
							aListBx1[oListBx1:nAt,13],;
							aListBx1[oListBx1:nAt,14]}}

		@ 010, 440 BUTTON '&Incluir' Size 45, 15 Action( IIF( flVlTpPed(),lContinua:=U_F0119902(cPedCmp, cCond, {@aRecnoSE2RA}, , cCodFor, cLoja, aRatCTBPC, aAdtPC, @cCondPAdt),oDlgLbx:End()),oDlgLbx:End()) of oDlgLbx Pixel

		@ 028, 440 BUTTON '&Visualizar' Size 45, 15 Action( lContinua:=fVisual(aListBx1[oListBx1:nAt,14]),oDlgLbx:End()) of oDlgLbx Pixel

		@ 046, 440 BUTTON '&Posição' Size 45, 15 Action( lContinua:=fPosicao(aListBx1[oListBx1:nAt,14]),oDlgLbx:End()) of oDlgLbx Pixel

		@ 064, 440 BUTTON '&Excluir' Size 45, 15 Action( lContinua:=U_F0119906(aListBx1[oListBx1:nAt,01],;
		                                                                       aListBx1[oListBx1:nAt,02],;
																			   aListBx1[oListBx1:nAt,03],;
																			   aListBx1[oListBx1:nAt,04],;
																			   aListBx1[oListBx1:nAt,05],;
																			   aListBx1[oListBx1:nAt,06],;
																			   aListBx1[oListBx1:nAt,07],;
																			   aListBx1[oListBx1:nAt,08],;
																			   aListBx1[oListBx1:nAt,09],;
																			   aListBx1[oListBx1:nAt,10],;
																			   aListBx1[oListBx1:nAt,11],;
																			   aListBx1[oListBx1:nAt,12],;
																			   aListBx1[oListBx1:nAt,13],;
																			   aListBx1[oListBx1:nAt,14],;
																			   SC7->C7_NUM),;
																			   oDlgLbx:End()) of oDlgLbx Pixel

		@ 200, 440 BUTTON '&Fechar'  Size 45, 15 Action( oDlgLbx:End()) of oDlgLbx Pixel

		Activate MsDialog oDlgLbx
EndDo
 
RestArea(aArea)

Return .T.

/*/{Protheus.doc} fVisual
    - Visualiza o titulo posicionado
    @type  Function
    @author Gilvan Reis
    @since 06/08/2025
/*/
Static Function fVisual(RECSE2)

    Local aArea       := FWGetArea()
    Local aAreaE2     := SE2->(FWGetArea())
    Local nOpcao      := 0

	IF !Empty(RECSE2)

		SE2->(dbGoto(RECSE2))
		
		//Chama a função
		nOpcao := AxVisual("SE2",RECSE2,2)
	Else
		FWAlertInfo("Posicione sobre um titulo para visualizar !","VISUALIZAR")
	Endif
     
    FWRestArea(aAreaE2)
    FWRestArea(aArea)
	
Return .T.

/*/{Protheus.doc} fPosicao
    - Visualiza a posicao financeira do titulo posicionado
    @type  Function
    @author Gilvan Reis
    @since 16/12/2025
/*/
Static Function fPosicao(RECSE2)

    Local aArea       := FWGetArea()
    Local aAreaE2     := SE2->(FWGetArea())
    
	IF !Empty(RECSE2)

		SE2->(dbGoto(RECSE2))

		//Chama a função padrão
		Fc050Con()
    Else
		FWAlertInfo("Posicione sobre um titulo para visualizar a posição financeira !","POSIÇÃO FINANCEIRA")
	Endif

    FWRestArea(aAreaE2)
    FWRestArea(aArea)
	
Return .T.

/*/{Protheus.doc} fRetTotPed

Retorna o valor total do pedido de compra

@author Gilvan Reis
@since 06/08/2025
/*/

User Function fRetTotPed(_Filial,_cNumPed,_cForne,_cLoja)

 /*
Cálculo de total do PC utilizando a função MaFisRet
https://tdn.totvs.com/pages/releaseview.action?pageId=605867908
*/

	Local cAliasTot := GetNextAlias()
	Local nRetTot   := 0
	Local aCampos	:= {}
	Local nCampoAtu := 0
	Local cCampoAtu := ""
	Local cValidAtu := ""
	Local aValids	:= {}
	Local nPosInici := 0
	Local nPosFinal := 0 
	Local cReferenc := ""
	Local nItem 	:= 0

	BeginSQL alias cAliasTot
		SELECT * 
		FROM %Table:SC7% SC7    
		WHERE SC7.%NotDel%   
		AND SC7.C7_FILIAL  = %Exp:_Filial%   
		AND SC7.C7_NUM     = %Exp:_cNumPed%    
		AND SC7.C7_FORNECE = %Exp:_cForne%    
		AND SC7.C7_LOJA    = %Exp:_cLoja%
	EndSQL
	(cAliasTot)->(DbGoTop())

	//Inicializa o cálculo fiscal
	
	//Busca todos os campos da SC7 e em seguida, todos os valids, que tenham "MAFISREF"

	aCampos := SC7->(DbStruct())
	For nCampoAtu := 1 To Len(aCampos)
		cCampoAtu := aCampos[nCampoAtu][1]
		cValidAtu := Alltrim(Upper( GetSX3Cache(cCampoAtu, "X3_VALID") ))
		//Se tiver o MAFISREF na validação, vamos adicionar num segundo array
		If "MAFISREF" $ cValidAtu
			aAdd(aValids, {cCampoAtu, cValidAtu})
		EndIf
	Next

	//Encerra o cálculo fiscal caso tenha algum em memória
	MaFisEnd()

	//Inicializa o cálculo fiscal
	MaFisIni(_cForne, _cLoja, "F", "N", "R", {})

	//Agora percorre todos os itens do pedido de compras
	While ! EoF()
		//Inicia o carregamento do item do pedido
		nItem++
		MaFisIniLoad(nItem)

		//Percorre os valids de campo
		For nCampoAtu := 1 To Len(aValids)
			cCampoAtu := aValids[nCampoAtu][1]
			cValidAtu := aValids[nCampoAtu][2]

			//Busca as posições inicias e finais dentro do MAFISREF
			nPosInici  := At('MAFISREF("', cValidAtu) + 10
			nPosFinal  := At('","MT120",', cValidAtu)

			//Pega apenas o conteúdo entre a posição inicial e final
			cReferenc := SubStr(cValidAtu, nPosInici, nPosFinal - nPosInici)
			
			//Carrega a informação da SC7 para o cálculo fiscal
			MaFisLoad(cReferenc, &("(cAliasTot)->"+ cCampoAtu), nItem)
		Next
		
		//Encerra o carregamento do item do pedido
		MaFisEndLoad(nItem, 2)
		(cAliasTot)->(DbSkip())
	EndDo

	nRetTot := MaFisRet(,"NF_TOTAL")

	(cAliasTot)->(DbCloseArea())

Return nRetTot

/*/{Protheus.doc} flVlTpPed

Valida se o pedido de compra possui liberação por alçada

@author Gilvan Reis
@since 06/08/2025
/*/
Static Function flVlTpPed()

Local lRet := .T.
Local cMsg := ""

	IF SC7->C7_CONAPRO <> 'B'
		lRet := .T.
	Else
		lRet := .F.
		cMsg := "O status do pedido de compra não permite a inclusão do PA, verifique !!"
	Endif

	If !Empty(cMsg)
		FWAlertInfo(cMsg,"ATENÇÃO")
	EndIF

Return lRet
