#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#include "totvs.ch"


#Define CRLF Chr(13) + Chr(10)

User Function CVMSER02()
Local cTitulo	:= "Sugestao de Compras"
Local nPos
Local _oTable
Local cAliasTRB	 := GetNextAlias()
//Static aMarcado := {} // Armazena checkboxes
aCampos := {}
	// Campos utilizados na consulta e no Browse
	//			   { Alias	, Campo			    , Tipo	, Titulo		 				, Tamanho	, Decimal	, Pict 				   	, Browse	}
    AAdd(aCampos, { "", "CHK", "C", "Sel", 4, 0, "@!", .T. }) // 'CHK' é só um identificador
    Aadd( aCampos, { "SD2"	, "CHASSI"  	  , "C"  	, "CHASSI"	 					, 20	  	, 0			, 				   	, .T.		})	// [2] CHASSI
    Aadd( aCampos, { "VV2"	, "DESCR"  	    , "C"  	, "DESCR"	 					  , 30	  	, 0			, 				   	, .T.		})	// [3] DESCR
    Aadd( aCampos, { "SA1"	, "CLIENTE"  	  , "C"  	, "CLIENTE"	 					, 40	  	, 0			, 				   	, .T.		})	// [4] CLIENTE
    Aadd( aCampos, { "SA1"	, "CPF_CNPJ"    , "C"  	, "CPF_CNPJ"	 				, 14	  	, 0			, 				   	, .T.		})	// [5] CPF_CNPJ
    Aadd( aCampos, { "SD2"	, "DT_EMISSAO"  , "C"  	, "DT_EMISSAO"	 			, 8 	  	, 0			, 			   	  , .T.		})	// [6] DT_EMISSAO
    Aadd( aCampos, { "SD2"	, "NF"  	      , "C"  	, "NOTA_FISCAL"	 			, 9 	  	, 0			, 				   	, .T.		})	// [7] NOTA_FISCAL
    Aadd( aCampos, { "VV0"	, "PEDIDO"  	  , "C"  	, "PEDIDO"	 					, 6	  	  , 0			, 				   	, .T.		})	// [8] PEDIDO
    Aadd( aCampos, { "SA1"	, "LOJA"  	    , "C"  	, "LOJA"	 				    , 50	  	, 0			, 				   	, .T.		})	// [9] LOJA

    aBrow	:= {}	// Apresenta no Browse
    aStru	:= {}	// Estrutura do Banco
    aMarcado := {}
    
    For nPos := 1 To Len(aCampos)

		If aCampos[nPos,Len(aCampos[nPos])]		//Valida se a coluna irá para o Browse

            Aadd(aBrow,{ aCampos[nPos,4],;		//titulo
                            aCampos[nPos,2],;	//campo
                            aCampos[nPos,3],;	//tipo
                            aCampos[nPos,5],;	//tamanho    
                            aCampos[nPos,6],;	//decimal
                            aCampos[nPos,7],;	//pict
                            "";					//Combo
                        })

        Endif

        Aadd(aStru, { aCampos[nPos,02], aCampos[nPos,03], aCampos[nPos,05], aCampos[nPos,06] })

    Next

    _oTable := FWTemporaryTable():New()
    _oTable:SetFields(aStru)
    _oTable:Create()
    cAliasSai := _oTable:GetAlias()

    cTable := _oTable:GetRealName()

    

    cQuery :="       SELECT          "+ CRLF
    cQuery +="              SD2.D2_NUMSERI AS CHASSI,                           "+ CRLF
    cQuery +="              VV2.VV2_DESMOD AS DESCR,                            "+ CRLF
    cQuery +="              SA1.A1_NOME AS CLIENTE,                             "+ CRLF
    cQuery +="              SA1.A1_CGC AS CPF_CNPJ,                             "+ CRLF
    cQuery +="              SD2.D2_EMISSAO AS DT_EMISSAO,                       "+ CRLF
    cQuery +="              SD2.D2_DOC AS NF,                                   "+ CRLF
    cQuery +="              VV0.VV0_NUMPED AS PEDIDO,                           "+ CRLF
    cQuery +="              SA1.A1_NREDUZ AS LOJA                               "+ CRLF
    cQuery +="        FROM " + RetSqlName("SD2") + " SD2                        "+ CRLF
    cQuery +="        JOIN " + RetSqlName("VV1") + " VV1                        "+ CRLF
    cQuery +="              ON VV1.VV1_FILIAL  = '" + FWxFilial("VV1") + "'     "+ CRLF
    cQuery +="              AND VV1.VV1_CHASSI = SD2.D2_NUMSERI                 "+ CRLF
    cQuery +="              AND VV1.D_E_L_E_T_ = ' '                            "+ CRLF
    cQuery +="        JOIN " + RetSqlName("VV2") + " VV2                        "+ CRLF
    cQuery +="              ON  VV2.VV2_FILIAL = '" + FWxFilial("VV2") + "'     "+ CRLF
    cQuery +="              AND VV2.VV2_CODMAR = VV1.VV1_CODMAR                 "+ CRLF
    cQuery +="              AND VV2.VV2_MODVEI = VV1.VV1_MODVEI                 "+ CRLF
    cQuery +="              AND VV2.VV2_SEGMOD = VV1.VV1_SEGMOD                 "+ CRLF
    cQuery +="              AND VV2.D_E_L_E_T_ = ' '                            "+ CRLF
    cQuery +="        JOIN " + RetSqlName("SA1") + " SA1                        "+ CRLF
    cQuery +="              ON  SA1.A1_FILIAL  = '" + FWxFilial("SA1") + "'     "+ CRLF
    cQuery +="              AND SA1.A1_COD = SD2.D2_CLIENTE                     "+ CRLF
    cQuery +="              AND SA1.A1_LOJA = SD2.D2_LOJA                       "+ CRLF
    cQuery +="              AND SA1.A1_CGC LIKE '29402622%'                     "+ CRLF
    cQuery +="              AND SA1.D_E_L_E_T_ = ' '                            "+ CRLF
    cQuery +="        JOIN " + RetSqlName("VV0") + " VV0                        "+ CRLF
    cQuery +="              ON  VV0.VV0_FILIAL = '" + FWxFilial("VV0") + "'     "+ CRLF
    cQuery +="              AND VV0.VV0_NUMPED = SD2.D2_PEDIDO                  "+ CRLF
    cQuery +="              AND VV0.VV0_CODCLI = SD2.D2_CLIENTE                 "+ CRLF
    cQuery +="              AND VV0.VV0_LOJA = SD2.D2_LOJA                      "+ CRLF
    cQuery +="              AND VV0.VV0_TIPVEN = '01'                           "+ CRLF
    cQuery +="              AND VV0.D_E_L_E_T_ = ' '                            "+ CRLF
    cQuery +="        WHERE                                                     "+ CRLF
    cQuery +="              SD2.D2_FILIAL = '" + FWxFilial("SD2") + "'          "+ CRLF
    cQuery +="              AND SD2.D2_DOC <> ' '                               "+ CRLF
    cQuery +="              AND SD2.D2_NUMSERI <> ' '                           "+ CRLF
    cQuery +="              AND SD2.D_E_L_E_T_ = ' '                            "+ CRLF

    nStatus := TCSqlExec(cQuery)

    DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTRB, .F., .T. )

    DbSelectArea((cAliasTRB))
	  nTotReg := Contar(cAliasTRB,"!Eof()")
	  (cAliasTRB)->(dbGoTop())

		oBrowse := FWMBrowse():New()
		oBrowse:SetAlias(cAliasTRB)
		oBrowse:SetDescription(cTitulo)

For nPos := 1 To Len(aBrow)
	_xValor := aBrow[nPos,2]
	oColumn := FWBrwColumn():New()
	// Se for o campo do checkbox (coluna "CHK")
		If _xValor == "CHK"
		oColumn:SetData({|| iif(aMarcado[oBrowse:nAt], "[X]", "[ ]") })
		oColumn:SetTitle("Sel")
		oColumn:SetSize(4)
		oColumn:SetEdit(.F.)
	Else
		oColumn:SetData(&("{ ||" + _xValor + " }"))
		oColumn:SetTitle(aBrow[nPos,1])
		oColumn:SetSize(aBrow[nPos,4])
		oColumn:SetDecimal(aBrow[nPos,5])
		oColumn:SetPicture(aBrow[nPos,6])
		oColumn:SetEdit(.T.)
	EndIf
	  oBrowse:SetColumns({oColumn})
Next

		oBrowse:DisableDetails()
		oBrowse:SetAmbiente(.F.)
		oBrowse:SetWalkThru(.F.)
		oBrowse:ForceQuitButton()    
    oBrowse:Refresh(.T.) // Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
		// Botão para processar o calculo da sugestão de compras
		oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | ProcSuge( @_oSay) } , "Calculando Sugestão de Compras", "Aguarde..."	)  },,,, .F., 2 )
    For nPos := 1 To nTotReg
	AAdd(aMarcado, .F.)
Next

// Alternar seleção no clique duplo
oBrowse:bLDblClick := {|| aMarcado[oBrowse:nAt] := !aMarcado[oBrowse:nAt], oBrowse:Refresh() }

    oBrowse:Activate() 
		


    MsgAlert('Rodou o programa')

return
