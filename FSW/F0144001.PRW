#INCLUDE "TOTVS.CH"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0144001()
			Acrescenta filtro avançado na seleção de títulos para borderôs de pagamento
@author 	Renato B
@since 		08/12/2025
/*/
//-----------------------------------------------------------------------------

User Function F0144001()
	Local aArea
	Local _cRet     := ""
	Local nMv
	Local aMvPar	:= {}

	// Filtro Avançado
	Private _aParInf    := {}
	Private cProFilFil  := ""
	Private c1Avancado  := ""
	Private c1CpAvanc   := ""
	Private c2Avancado  := ""
	Private c2CpAvanc   := ""
	Private c3Avancado  := ""
	Private c3CpAvanc   := ""
	Private c4Avancado  := ""
	Private c4CpAvanc   := ""
	Private c5Avancado  := ""
	Private c5CpAvanc   := ""
	Private c6Avancado  := ""
	Private c6CpAvanc   := ""

	For nMv := 1 To 40
		aAdd( aMvPar, &( "MV_PAR" + StrZero( nMv, 2, 0 ) ) )
	Next nMv

	If Pergunte("F0144001")

		aArea 		:= GetArea()
		_aParInf := { MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21,MV_PAR22,MV_PAR23}
		u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("COA_01440A",.F.,"000001"), 0) // 0 = _aparinf preenchido
   
		If ! Empty( mv_par02 )
			_cRet += " AND E2_FORNECE BETWEEN '"+mv_par01+"'  And '"+mv_par02+"'"  					+CRLF
		Endif
		If ! Empty( mv_par04 )
			_cRet += " AND E2_LOJA BETWEEN   '"+mv_par03+"'    And '"+mv_par04+"'"   				+CRLF
		Endif
		If ! Empty( mv_par06 )
			_cRet += " AND E2_NUM BETWEEN    '"+mv_par05+"' And '"+mv_par06+"'" 					+CRLF
		Endif
		If ! Empty( mv_par08 )
			_cRet += " AND E2_NATUREZ BETWEEN    '"+mv_par07+"' And '"+mv_par08+"'" 				+CRLF
		Endif
		If ! Empty( mv_par10 )
			_cRet += " AND E2_EMISSAO BETWEEN    '"+DTOS(mv_par09)+"' And '"+DTOS(mv_par10)+"'"		+CRLF
		Endif
		If ! Empty( mv_par12 )
			_cRet += " AND E2_EMIS1 BETWEEN    '"+DTOS(mv_par11)+"' And '"+DTOS(mv_par12)+"'"		+CRLF
		Endif
		If ! Empty( mv_par13 )
			_cRet += " AND E2_PREFIXO NOT IN "+FormatIn(alltrim(mv_par13), ";")								+CRLF
		Endif
		If ! Empty( mv_par14 )
			_cRet += " AND E2_TIPO NOT IN "+FormatIn(alltrim(mv_par14), ";")									+CRLF
		Endif
		If ! Empty( mv_par16 )
			_cRet += " AND E2_XTPSAP BETWEEN '"+mv_par15+"'  And '"+mv_par16+"'"  					+CRLF
		Endif

		_cRet += U_ExecFilAvanc( .T.) // FILTRO AVANCADO

		RestArea(aArea)
	Endif
	For nMv := 1 To Len( aMvPar )
		&( "MV_PAR" + StrZero( nMv, 2, 0 ) ) := aMvPar[ nMv ]
	Next nMv

Return _cRet

