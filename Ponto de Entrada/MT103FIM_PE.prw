#include "totvs.ch"
#include "protheus.ch"

#define CRLF chr(13) + chr(10)

User function MT103FIM()
Local _nOpcao		:= ParamIxb[1]											As Numeric
Local _nConfirma	:= ParamIxb[2]											As Numeric
Local _aArea	  	:= GetArea()											As Array
Local _cGrpMot  	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) 		As Character 	// GAP474 - ANAPOLIS
Local _cGrpPec  	:= AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) 		As Character	// GAP474 - FRANCO DA ROCHA
	//Caso não tenha sido confirmado ou não tenha opção
 	If _nConfirma <> 1 .Or. _nOpcao == 0
		Return Nil
	Endif  
	U_ZGenConOut("INICIO MT103FIM","MT103FIM")
	If ( AllTrim(FWCodFil()) $ _cGrpMot) 
      	zMontadora(_nOpcao, _nConfirma, _cGrpMot, _cGrpPec)
   	Else
      	zCaoaSp(_nOpcao, _nConfirma, _cGrpMot, _cGrpPec) //Executa o p.e. CaoaSp
   	EndIf
	U_ZGenConOut("FINAL MT103FIM","MT103FIM")
RestArea(_aArea)
Return Nil

/*
==============================================================================================
Programa.:              zMontadora
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada Montadora
@historico	GAP493 - Inclusao Automatica Produto x Fornecedor DAC - 05/03/2026
===============================================================================================
*/
Static Function zMontadora(_nOpcao, _nConfirma, _cGrpMot, _cGrpPec)
Local _ctpImp        := ""										As Character

Begin Sequence 
	//Se for Exclusão
	If _nOpcao == 5 //PARAMIXB[1] == 5 .and. PARAMIXB[2] == 1 // exclusao e usuario confirmou a operacao
		// tratamento para exclusao para o SAP
		If Findfunction("U_CMVSAP14")
			U_CMVSAP14("1")
		Endif	
		//GAP420  Alçada de emissao de nf no Protheu
    	If ExisteSX2("ZZR") .And. FindFunction("U_ZFATF031_MVC") 
			Processa({||ZMT103FUMR()},'Solicitação Remessa','Atuaizando Solicitação de Remessa - CAOA')
    	Endif 
		//sair
		Break
	Endif

	//Caso seja alteraçao ou inclusão
	If _nOpcao ==  3 .Or. _nOpcao == 4 
		//somente para alteracãao
		If _nOpcao == 4 .And. MV_PAR17 == 2 .And. FindFunction("U_CMVCOMVE")  
			_ctpImp := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")		
			If Posicione("ZZ8", 1, FwxFilial("ZZ8") + _ctpImp, "ZZ8_TIPO") = "000005"
				Processa({||U_CMVCOMVE(SF1->F1_FILIAL,SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA)},'Integrações','Concluindo Integrações - CAOA')
			EndIf
		EndIf

		If Findfunction("U_CMVCOM01")
			U_CMVCOM01()
		Endif

		// tratamento para gravacao das entidades contabeis
		If Findfunction("U_CMVSAP23")
			U_CMVSAP23()
		Endif
	
		// Insere dados adicionais da nota de entrada quando for nota de importacao cbu
		// EIC 108
		If Findfunction("U_ZEICF009") 
			Processa({|| U_ZEICF009() }, 'EIC', 'Dados adicionais Doc Entrada (CD9)')		
		Endif

		// Insere dados adicionais da nota de entrada quando for nota DE CONTAINER "filha"
		// EIC 108
		If Vazio(SF1->F1_XMSGADI) == .F. .And. Findfunction("U_ZEICF017") 
			Processa({|| U_ZEICF017() }, 'EIC', 'Dados adicionais Doc Entrada (CD5)')		
		Endif

		If findfunction("U_ZEICF033")  
        	Processa({|| U_ZEICF033() }, 'EIC', 'Dados adicionais Doc Entrada (ICMS)')
		Endif

	Endif	
End Sequence
Return Nil

/*
==============================================================================================
Programa.:              zCaoaSp
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada CaoaSp
===============================================================================================
*/
Static Function zCaoaSp(_nOpcao, _nConfirma, _cGrpMot, _cGrpPec)
Local _ctpImp       := ""													As Character
Local _cEnvRgLog    := Alltrim(Getmv("CMV_WSR034")) 						As Character// Envia para RgLog - S/N (SIM/NAO)
Local _cFilFRocha   := AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))		As Character

Begin Sequence 
	//Exclusao
	If _nOpcao == 5
		// tratamento para exclusao para o SAP
		//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
		If ( AllTrim(FWCodFil()) $ _cFilFRocha) .And. FindFunction("U_ZSAPF014") ///Franco da Rocha 
			U_ZSAPF014("1")
		EndIf
		Break
	Endif

	//Caso seja alteraçao ou inclusão
	If _nOpcao ==  3 .Or. _nOpcao == 4 
		//If FindFunction("U_CMVCOMVE") .And. _nOpcao == 4 .And. nConfirma == 1 .And. MV_PAR17 == 2
		If FindFunction("U_CMVCOMVE") .And. _nOpcao == 4 .And. MV_PAR17 == 2
			_ctpImp := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")		
			If Posicione("ZZ8", 1, FwxFilial("ZZ8") + _ctpImp, "ZZ8_TIPO") = "000005"
				Processa({||U_CMVCOMVE(SF1->F1_FILIAL,SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA)},'Integrações','Concluindo Integrações - CAOA')
			EndIf
		EndIf
	
		If findfunction("U_CMVCOM01")
			U_CMVCOM01()
		Endif

		// tratamento para gravacao das entidades contabeis
		//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
		If ( AllTrim(FWCodFil()) $ _cFilFRocha) .And. FindFunction("U_ZSAPF023")
			U_ZSAPF023()
		Endif	
	
		// Insere dados adicionais da nota de entrada quando for nota de importacao cbu
		// EIC 108
		If FindFunction("U_ZEICF009") 
			Processa({|| U_ZEICF009() }, 'EIC', 'Dados adicionais Doc Entrada (CD9)')		
		Endif

		// Insere dados adicionais da nota de entrada quando for nota DE CONTAINER "filha"
		// EIC 108
		If Vazio(SF1->F1_XMSGADI) == .F. .And. FindFunction("U_ZEICF017") 
			Processa({|| U_ZEICF017() }, 'EIC', 'Dados adicionais Doc Entrada (CD5)')		
		Endif
		//If ( ( FwCodEmp() == "2020" .And. FwFilial() == "2001" ) .Or. ( FwCodEmp() == "9010" .And. FwFilial() == "HAD1" ) ) .And. nConfirma == 1 .And. _cEnvRgLog == "S" //Executa o p.e. somente para Barueri.
		If ( AllTrim(FWCodFil()) $ _cFilFRocha ) .And. _cEnvRgLog == "S" .And. FindFunction("U_ZWSR010") // GAP474 - FRANCO DA ROCHA
			Processa({|| U_ZWSR010(SF1->F1_DOC, SF1->F1_SERIE, SF1->F1_FORNECE, SF1->F1_LOJA, .F., SF1->F1_TIPO) }, 'Doc Entrada', 'Envia Integração RgLog')		
		Endif
		//Atualizar Produto X Cliente
		ZMT103FSA7()

	Endif
End Sequence	
Return Nil



//DAC - Deniso 22/08/2025
//GAP420  Alçada de emissao de nf no Protheu
//função para verificar e cancelar a nota de saida
Static Function ZMT103FUMR( )
Local _cAliasPesq  	:= GetNextAlias()								As Character
Local _cStatus		:= "4"											As Character  //Aguardando Devolução
Local _cMsg			:= ""											As Character

Begin Sequence
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT COALESCE( ZZR.R_E_C_N_O_, 0) 		AS  NREGZZR
        FROM %Table:ZZR% ZZR
       	WHERE ZZR.%NotDel% 
            AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
            AND ZZR.ZZR_NFERET 	= %Exp:SF1->F1_DOC% 
            AND ZZR.ZZR_NFESER 	= %Exp:SF1->F1_SERIE% 
	EndSql
	//Caso não localize não preciso interagir com ZZR
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGZZR == 0
		Break
	EndIf	
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	If ZZR->ZZR_STATUS  <> "5"  //Status de Retorno 
		_cMsg 		:= "Solicitação "+ZZR->ZZR_NUM+" referente ao Cancelamento da Nota de Retorno  "+SF1->F1_SERIE+"-"+SF1->F1_DOC+" esta com Status Atual "+ZZR->ZZR_STATUS+" não será atualizado o Status, cerificar ADM SISTEMAS !"
		_cStatus	:= ZZR->ZZR_STATUS   //Mantenho Status Atual
		FWAlertWarning(_cMsg,"ATENCAO")
	Else 	
		_cMsg 		:= "Liberação Solicitação "+ZZR->ZZR_NUM+" referente Nota de Retorno "+SF1->F1_SERIE+"-"+SF1->F1_DOC+" cancelada, Status Atual "+ZZR->ZZR_STATUS+" Solicitacao !"
	Endif 
	//Atualiza 
    RecLock('ZZR', .F.)
	ZZR->ZZR_NFERET		:= ""
	ZZR->ZZR_NFESER		:= ""
 	ZZR->ZZR_STATUS 	:= _cStatus 			//Status da operação Aguardando nota
	ZZR->(MsUnLock())
	//Gravar OBSMOV 
	U_ZFT31GRVO( _cMsg )   //ZFAT31B
End Sequence
If !Empty(_cMsg)	
    U_ZGenConOut("MT103FIM "+_cMsg,"ZMT103FUMR")
Endif 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil


/*/{Protheus.doc} ZMT103FSA7
Função responsavel por atualizr Amarração Produto x Cliente 
@type function
@author 	DAC- Denilso
@since 		05/03/2026
@version 	1.0
@historico	GAP493 - Inclusao Automatica Produto x Fornecedor DAC - 05/03/2026
/*/

Static Function ZMT103FSA7()
Local _cAliasPesq  	:= GetNextAlias()									As Character
Local _cTesG    :=  AllTrim(SuperGetMv('CAOA_TESGAR',.F.,"119"))		As Character  
Local _cTESPesq	:= ""													As Character
local _cQuebra  := ";"													As Character
Local _aTes 	:= {}													As Array
Local _nPos																As Numeric
//Local _lJob 	:= IsBlind()											As Float 	
Begin Sequence
	If Empty(_cTesG)
		Break
	Endif
	_aTes 		:= StrTokArr( _cTesG,  _cQuebra )

	_cTESPesq 	:= "("
	For _nPos := 1 To Len(_aTes)
		_cTESPesq 	+= "'"+_cTesG+"'"
		If _nPos < Len(_aTes)
			_cTESPesq 	+= ","
		Endif
	Next
	_cTESPesq 	+= ")"
	_cTESPesq 	:= "%"+_cTESPesq+"%"
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT COALESCE( SA7.R_E_C_N_O_, 0) 	AS NREGSA7
				,SD1.D1_COD						AS CODSD1
        FROM %Table:SA7% SA7
		JOIN  %Table:SD1% SD1
			ON  SD1.%NotDel%			
		    AND SD1.D1_FILIAL   = %Exp:SF1->F1_FILIAL%
		    AND SD1.D1_DOC      = %Exp:SF1->F1_DOC%
		    AND SD1.D1_SERIE    = %Exp:SF1->F1_SERIE%
		    AND SD1.D1_FORNECE  = %Exp:SF1->F1_FORNECE%
		    AND SD1.D1_LOJA     = %Exp:SF1->F1_LOJA% 
		    AND SD1.D1_TES      IN %Exp:_cTESPesq%				
       	WHERE SA7.%NotDel% 
			AND SA7.A7_FILIAL  	= %xFilial:SA7%	
			AND SA7.A7_CLIENTE 	= SD1.D1_FORNECE 			
			AND SA7.A7_LOJA    	= SD1.D1_LOJA 			
			AND SA7.A7_PRODUTO 	= SD1.D1_COD 				
	EndSql
	//Caso não localize não preciso interagir com SA7
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSA7 == 0
		Break
	EndIf	
	While (_cAliasPesq)->(!Eof())
		SA7->(DbGoto((_cAliasPesq)->NREGSA7))
		_cCodCli := (_cAliasPesq)->CODSD1
		//caso tenha R
		If SubsTr(_cCodCli,1,2) == 'R-'
			_cCodCli := SubsTr(_cCodCli,3)
		Endif
		If AllTrim(_cCodCli) <> AllTrim(SA7->A7_CODCLI)
	    	RecLock('SA7', .F.)
			SA7->A7_CODCLI	:= _cCodCli
			SA7->(MsUnLock())
		Endif	
		(_cAliasPesq)->(DbSkip())
	EndDo
End Sequence

Return Nil
