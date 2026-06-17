#INCLUDE "PROTHEUS.CH" 
#include "MSGRAPHI.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE 'FONT.CH'
#INCLUDE 'COLORS.CH'
#INCLUDE "totvs.ch"
#INCLUDE "rwmake.ch"
#INCLUDE "TBICONN.CH"
#Include "MSMGADD.CH"

/*/{Protheus.doc} ZFATF028
@author A.Carlos
@since 	03/06/2026
@version 1.0
@return 
@obs	 
@history    Gera browse p/ Liberação de Embarque
@type function
/*/
User Function ZFATF028()
Private aCampos     := {}
Private cArqTrb
Private cIndice1    := ""
Private lMarcar  	:= .F.
Private aSeek       := {}
Private aFieFilter  := {}
Private cQuery		:= ""
Private cAliasSQL	:= GetNextAlias()
Private oBrowse 	:= Nil
Private cCadastro 	:= "Liberação de Embarque"
Private aParamBox   := {}
Private aRetPer     := ""
Private cAliasSC    := 'TRB'
Private oDlg
Private nPasso      := 0
Private lRet        := .T.
Private _cNomeUs    := cUserName
Private _cCodUs     := __cUserId
Private _Vez        := 1
Private _DesMot     := ""
Private _cMail      := ""
Private _Emis       := ""
Private _Ped        := ""
Private _TpV        := ""

Private _dDtIni     := ""
Private _dDtFim     := ""
Private _cRot       := "ZFATF028" 

    //Usuario = solicitante, cadastrado na tabela - DbSeek( xFilial("SZX") + cUser + UPPER(Alltrim(cRotina)) ), para não acessar
    //IF U_ZGENUSER( RetCodUsr() ,"ZFATF028" ,.T.) = .F. 
   	//   RETURN Nil
	//ENDIF

    If Select( (cAliasSQL) ) > 0
       (cAliasSQL)->(DbCloseArea())
    EndIf

    aAdd(aParamBox,{ 1, "Emissão de  " , Date(), "D", "", "","", 50,.F.})
    aAdd(aParamBox,{ 1, "Emissão até " , Date(), "D", "", "","", 50,.F.})

    If !ParamBox(aParamBox, "Parâmetros", @aRetPer )
        Return Nil
    EndIf

	cQuery := fQuery()   //Gera o TRB

    cQuery := ChangeQuery(cQuery)
    DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasSQL, .T., .T. )

    DbSelectArea((cAliasSQL))
    (cAliasSQL)->(dbGoTop())
    If !(cAliasSQL)->(Eof())

        //Criar a tabela temporária
        AAdd(aCampos,{"TR_OK"  	       ,"C",002,0}) //Este campo será usado para marcar/desmarcar
        AAdd(aCampos,{"TR_FILIAL"      ,"C",010,0})
        AAdd(aCampos,{"TR_NOTA"        ,"C",010,0})
        AAdd(aCampos,{"TR_SERIE"       ,"C",003,0})
        AAdd(aCampos,{"TR_EMISSAO"     ,"D",008,0})
        AAdd(aCampos,{"TR_CHASSI"      ,"C",030,0})
        AAdd(aCampos,{"TR_DESCRI"      ,"C",060,0})
        AAdd(aCampos,{"TR_EMISPED"     ,"D",008,0})        ]
        AAdd(aCampos,{"TR_PEDIDO"      ,"C",010,0})
        AAdd(aCampos,{"TR_TPVENDA"     ,"C",002,0})
        AAdd(aCampos,{"TR_NOME"        ,"C",040,0})
        AAdd(aCampos,{"TR_NREDUZ"      ,"C",020,0})
        AAdd(aCampos,{"TR_OPCION"      ,"C",006,0})
        AAdd(aCampos,{"TR_DESCOPC"     ,"C",040,0})
        AAdd(aCampos,{"TR_COREXT"      ,"C",040,0})
        AAdd(aCampos,{"TR_MODVEI"      ,"C",040,0})
        AAdd(aCampos,{"TR_FABMOD"      ,"C",040,0})
        AAdd(aCampos,{"TR_VALTAB"      ,"N",010,2})
        AAdd(aCampos,{"TR_VALFAT"      ,"N",010,2})
        AAdd(aCampos,{"TR_CHVNFE"      ,"N",020,2})
        AAdd(aCampos,{"TR_FORPAG"      ,"C",003,0})
        AAdd(aCampos,{"TR_DESCCP"      ,"C",040,0})
        AAdd(aCampos,{"TR_FORPAG"      ,"C",040,0})
        AAdd(aCampos,{"TR_DESCTES"     ,"C",040,0}) 





       IIF( Empty( SToD( TRB->E1_EMISSAO ) ), "", SToD( TRB->E1_EMISSAO ) ),;    //--Dt Emiss„o Tit.
       IIF( Empty( SToD( TRB->E1_VENCTO  ) ), "", SToD( TRB->E1_VENCTO  ) ),;    //--Dt Vencimento Tit.
       IIF( Empty( SToD( TRB->E1_BAIXA   ) ), "", SToD( TRB->E1_BAIXA   ) ),;    //--Dt Baixa Financeira 


IIF( !EMPTY(TRB->VRJ_PEDIDO) , TRB->VRJ_PEDIDO , TRB->D2_PEDIDO ),;    //--Num. Pedido
        TRB->VV3_DESCRI,;    //--Rede
        TRB->VRK_CHASSI,;    //--Chassi
        TRB->VV2_OPCION,;    //--Opcional	
        TRB->VX5_DESCRI,;    //--Descr. Opcional	
        TRB->COREXT,;    //--Descr. Cor Externa
        IIF(!Empty( TRB->VRK_MODVEI ) , TRB->VRK_MODVEI , TRB->C6_XMODVEI ) ,;    //--Modelo           
        IIF(!Empty( TRB->VRK_FABMOD ) , TRB->VRK_FABMOD , TRB->C6_XFABMOD ) ,;    //--Ano Fabr/Mod
        TRB->VV0_NUMNFI,;    //--Numero NF             
        TRB->VV0_SERNFI,;    //--Serie NF                
        IIF( Empty( SToD( TRB->VV0_DATEMI ) ), "", SToD( TRB->VV0_DATEMI ) ),;    //--Dt Emiss„o Pedido
        TRB->VRK_VALTAB,;    //--Vlr Tabela
        TRB->F2_VALFAT,;    //--Vlr Faturado
        TRB->F2_CHVNFE,;    //--Chave NF
        IIF( Empty( SToD( TRB->F2_EMISSAO ) ), "", SToD( TRB->F2_EMISSAO ) ),;  //--Dt Emiss„o Nota Fiscal
        TRB->VRJ_FORPAG,;
        TRB->E4_DESCRI,;
        TRB->VRL_XFORPA,;
        TRB->DESCRI,;                                                        
        IIF( Empty( SToD( TRB->E1_EMISSAO ) ), "", SToD( TRB->E1_EMISSAO ) ),;    //--Dt Emiss„o Tit.
        IIF( Empty( SToD( TRB->E1_VENCTO  ) ), "", SToD( TRB->E1_VENCTO  ) ),;    //--Dt Vencimento Tit.
        IIF( Empty( SToD( TRB->E1_BAIXA   ) ), "", SToD( TRB->E1_BAIXA   ) ),;    //--Dt Baixa Financeira  
        TRB->E1_VALOR,;    //--Valor Tit.
        TRB->E1_PARCELA,;    //--Parcela
        TRB->E1_SALDO,;    //--Saldo
        TRB->A1_CGC,;    //--CPF/CNPJ
        TRB->A1_NOME,;    //--Nome
        TRB->A1_MUN,;   //--Municipio
        TRB->A1_EST,;   //--Estado
        IIF( !Empty( TRB->D1_NFORI ), "Sim", "Não" ),;  //--DevoluÁ„o
        TRB->D1_DOC,;   //--NF Devolucao
        TRB->D1_SERIE,;  //--Serie NF Devolucao
        IIF( Empty( SToD( TRB->D1_EMISSAO ) ), "", SToD( TRB->D1_EMISSAO ) ),;    //--Dt NF Devolucao
        TRB->VV0_CODMAR,;  //--CÛd. Marca
        TRB->A1_NREDUZ })        AAdd(aCampos,{"TR_CNPJ"        ,"C",014,0})






















        //AAdd(aCampos,{"TR_RECO"        ,"N",010,0})

        //Se o alias estiver aberto, fechar para evitar erros com alias aberto
        If (Select("TRB") <> 0)
            dbSelectArea("TRB")
            TRB->(dbCloseArea())
        Endif

        cArqTrb  := CriaTrab(aCampos,.T.)
        cIndice1 := Alltrim(CriaTrab(,.F.))
        cIndice1 := Left(cIndice1,5) + Right(cIndice1,2) + "A"
        
        If File(cIndice1+OrdBagExt())
            FErase(cIndice1+OrdBagExt())
        EndIf
                    
        dbUseArea(.T.,,cArqTrb,"TRB",Nil,.F.)
        IndRegua("TRB", cIndice1, "TR_NOTA+TR_SERIE" ,,, "Indice Nota...")
        
        //Fecha todos os índices da área de trabalho corrente.
        dbClearIndex()

        //Acrescenta uma ou mais ordens de determinado índice de ordens ativas da área de trabalho.
        dbSetIndex(cIndice1+OrdBagExt())
        
        (cAliasSQL)->(dbGoTop())
        While (cAliasSQL)->(!Eof())
            If RecLock("TRB",.t.)
                TRB->TR_OK         := "  "
                TRB->TR_FILIAL     := (cAliasSQL)->E1_FILIAL
                TRB->TR_NOTA 	   := (cAliasSQL)->VV0_NUMNFI
                TRB->TR_SERIE      := (cAliasSQL)->VV0_SERNFI 
                TRB->TR_EMISSAO    := STOD((cAliasSQL)->E1_EMISSAO)
                TRB->TR_CHASSI     := (cAliasSQL)->VRK_CHASSI
                TRB->TR_DESCRI     := (cAliasSQL)->VX5_DESCRI
                TRB->TR_PEDIDO     := (cAliasSQL)->D2_PEDIDO
                TRB->TR_TPVENDA    := (cAliasSQL)->TPVENDA 
                TRB->TR_NOME       := (cAliasSQL)->A1_NOME 
                TRB->TR_NREDUZ     := (cAliasSQL)->A1_NREDUZ 
                TRB->TR_CNPJ       := (cAliasSQL)->A1_CGC 
                //TRB->TR_RECO       := (cAliasSQL)->D2RECO                
                TRB->(MsUnLock())
            Endif
            (cAliasSQL)->(DbSkip())
        EndDo

        (cAliasSQL)->(DbCloseArea())
        TRB->(DbGoTop())
        
        If TRB->(!Eof())
            aAdd(aSeek,{"NF"	        ,{{ ""    ,"C"    ,009    ,000    ,"NOTA"    ,"@!"   }} } )
            oBrowse:= FWMarkBrowse():New()
            oBrowse:SetDescription(cCadastro) //Titulo da Janela
            oBrowse:SetAlias("TRB") //Indica o alias da tabela que será utilizada no Browse
            oBrowse:SetFieldMark("TR_OK") //Indica o campo que deverá ser atualizado com a marca no registro
            oBrowse:oBrowse:SetDBFFilter(.T.)
            oBrowse:oBrowse:SetUseFilter(.T.) //Habilita a utilização do filtro no Browse
            oBrowse:oBrowse:SetFixedBrowse(.T.)
            oBrowse:SetWalkThru(.F.) //Habilita a utilização da funcionalidade Walk-Thru no Browse
            oBrowse:SetAmbiente(.T.) //Habilita a utilização da funcionalidade Ambiente no Browse
            oBrowse:SetTemporary(.T.) //Indica que o Browse utiliza tabela temporária
            oBrowse:oBrowse:SetSeek(.T.,aSeek) //Habilita a utilização da pesquisa de registros no Browse
            oBrowse:oBrowse:SetFilterDefault("") //Indica o filtro padrão do Browse
            oBrowse:oBrowse:SetFieldFilter(aFieFilter)
            oBrowse:DisableDetails()

            //Permite adicionar legendas no Browse
            //oBrowse:AddLegend("TR_ST=='N'","GREEN" 	,"Usuários Liberados")
            //oBrowse:AddLegend("TR_ST=='S'","RED"   	,"Usuários Bloqueados")

            //Adiciona uma coluna no Browse em tempo de execução
            oBrowse:SetColumns(ZFATF028T("TR_NOTA"        ,"Nota"      ,02 ,"@!"   ,0,006,0))
            oBrowse:SetColumns(ZFATF028T("TR_SERIE"	      ,"Serie"	   ,03 ,"@!"   ,1,004,0))
            oBrowse:SetColumns(ZFATF028T("TR_EMISSAO"     ,"Emissão"   ,04 ,"D"    ,1,006,0))
            oBrowse:SetColumns(ZFATF028T("TR_CHASSI"      ,"Chassi"    ,05 ,"@!"   ,1,020,0))
            oBrowse:SetColumns(ZFATF028T("TR_DESCRI"      ,"Descrição" ,06 ,"@!"   ,1,008,0))
            oBrowse:SetColumns(ZFATF028T("TR_PEDIDO"      ,"Pedido"    ,07 ,"@!"   ,1,006,0))
            oBrowse:SetColumns(ZFATF028T("TR_TPVENDA"     ,"TVENDA"    ,02 ,"@!"   ,0,006,0))
            oBrowse:SetColumns(ZFATF028T("TR_NOME"        ,"NOME"      ,02 ,"@!"   ,0,030,0))
            oBrowse:SetColumns(ZFATF028T("TR_NREDUZ"      ,"NREDUZ"    ,02 ,"@!"   ,0,006,0))
            oBrowse:SetColumns(ZFATF028T("TR_CNPJ"        ,"CNPJ"      ,02 ,"@!"   ,0,010,0))
            oBrowse:AddButton("Enviar por e-mail..."	  , { || ZFATF028G()},,,, .F., 2 )
                    
            oBrowse:bAllMark := { || ZFATF028I(oBrowse:Mark(),lMarcar := !lMarcar ), oBrowse:Refresh(.T.)  }
            oBrowse:Activate()
            oBrowse:oBrowse:Setfocus() //Seta o foco na grade
            
        Else
            Return
        EndIf

        //Limpar o arquivo temporário
        If File(cArqTrb)
           If !Empty(cArqTrb)
              Ferase(cArqTrb+GetDBExtension())
              Ferase(cArqTrb+OrdBagExt())
              cArqTrb := ""
              TRB->(DbCloseArea())
           Endif
        endif
    Else
        Alert("Não existem solicitações para o processamento com os parâmetros informados, revise os parâmetros!.")
    EndIf

Return(.T.)    


/*
=====================================================================================
Programa.:              Popular_Temporaria
Autor....:              A. Oliveira
Data.....:              03/06/2026
Descricao / Objetivo:   Função para Popular tabela Temporaria
Doc. Origem:                  
Solicitante:            Faturamento
Uso......:              U_ZFATF028
Obs......:
=====================================================================================
*/
Static Function Popular_Temporaria()
Local cQuery	:= ""
Local cAliasSQL := GetNextAlias()

    cQuery := " SELECT D2_FILIAL,D2_DOC NOTA,D2_SERIE SERIE,D2_EMISSAO EMISSAO,D2_NUMSERI CHASSI,SD2.R_E_C_N_O_ D2RECO, " + CRLF
    cQuery += " SC6.C6_DESCRI DESCRI,D2_PEDIDO PEDIDO,C5_XTIPVEN TPVENDA,A1_NOME NOME,A1_NREDUZ NREDUZ,A1_CGC CNPJ "         + CRLF
    cQuery += " FROM " + RetSQLName('SD2') + " SD2 "                    + CRLF
    cQuery += "     LEFT JOIN " + RetSQLName('SA1') + " SA1 "           + CRLF
    cQuery += "      	ON SA1.A1_COD      = SD2.D2_CLIENTE "           + CRLF
    cQuery += "      	AND SA1.A1_LOJA    = SD2.D2_LOJA    "           + CRLF
    cQuery += "         AND SA1.D_E_L_E_T_ = ' '            "           + CRLF
    cQuery += "     LEFT JOIN SC5010 SC5                    "           + CRLF
    cQuery += "         ON SC5.C5_NUM      = SD2.D2_PEDIDO  "           + CRLF
    cQuery += "         AND SC5.C5_FILIAL  = SD2.D2_FILIAL  "           + CRLF
    cQuery += "         AND SC5.D_E_L_E_T_ = ' '            "           + CRLF
    cQuery += "     LEFT JOIN SC6010 SC6                    "           + CRLF
    cQuery += "      	ON SC6.C6_NUM      = SC5.C5_NUM     "           + CRLF
    cQuery += "      	AND SC6.C6_FILIAL  = SC5.C5_FILIAL  "           + CRLF
    cQuery += "      	AND SC6.D_E_L_E_T_ = ' '            "           + CRLF
    cQuery += " WHERE SD2.D2_FILIAL = '2010022001'          "           + CRLF
    cQuery += "         AND SUBSTR(SA1.A1_CGC,1,10) = '2940262200' "    + CRLF
    cQuery += "         AND SD2.D2_DOC       <> ' '         "           + CRLF
    cQuery += "         AND SD2.D2_NUMSERI   <> ' '         "           + CRLF
    cQuery += "         AND SD2.D2_EMISSAO BETWEEN '" + Dtos(MV_par01) + "' AND '" + Dtos(MV_par02) + "' " + CRLF
    cQuery += "         AND SC5.C5_XTIPVEN   =  '01'        "           + CRLF

cQuery := ChangeQuery(cQuery)

DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasSQL, .T., .T. )

DbSelectArea((cAliasSQL))
(cAliasSQL)->(dbGoTop())

If !Empty(cArqTrb)
    Ferase(cArqTrb+GetDBExtension())
    Ferase(cArqTrb+OrdBagExt())
    cArqTrb := ""
    TRB->(DbCloseArea())
Endif

cArqTrb  := CriaTrab(aCampos,.T.)
cIndice1 := Alltrim(CriaTrab(,.F.))
cIndice1 := Left(cIndice1,5) + Right(cIndice1,2) + "A"

If File(cIndice1+OrdBagExt())
    FErase(cIndice1+OrdBagExt())
EndIf
            
dbUseArea(.T.,,cArqTrb,"TRB",Nil,.F.)
IndRegua("TRB", cIndice1, "TR_NOTA+TR_SERIE" ,,, "Indice Produto...")

//Fecha todos os índices da área de trabalho corrente.
dbClearIndex()

//Acrescenta uma ou mais ordens de determinado índice de ordens ativas da área de trabalho.
dbSetIndex(cIndice1+OrdBagExt())
      
While (cAliasSQL)->(!Eof())
    If RecLock("TRB",.t.)
        TRB->TR_OK         := "  "
        TRB->TR_FILIAL     := (cAliasSQL)->E1_FILIAL
        TRB->TR_NOTA 	   := (cAliasSQL)->VV0_NUMNFI
        TRB->TR_SERIE      := (cAliasSQL)->VV0_SERNFI 
        TRB->TR_EMISSAO    := STOD((cAliasSQL)->E1_EMISSAO)
        TRB->TR_CHASSI     := (cAliasSQL)->VRK_CHASSI
        TRB->TR_DESCRI     := (cAliasSQL)->VX5_DESCRI
        TRB->TR_PEDIDO     := (cAliasSQL)->D2_PEDIDO
        TRB->TR_TPVENDA    := (cAliasSQL)->TPVENDA 
        TRB->TR_NOME       := (cAliasSQL)->A1_NOME 
        TRB->TR_NREDUZ     := (cAliasSQL)->A1_NREDUZ 
        TRB->TR_CNPJ       := (cAliasSQL)->A1_CGC 
        //TRB->TR_RECO       := (cAliasSQL)->D2RECO  
        TRB->(MsUnLock())
    Endif
    (cAliasSQL)->(DbSkip())
EndDo

Return(.T.) 


/*
=====================================================================================
Programa.:              ZFATF028I
Autor....:              A. Oliveira
Data.....:              03/06/2026
Descricao / Objetivo:   Função para marcar/desmarcar todos os registros do grid
Doc. Origem:                  
Solicitante:            Faturamento
Uso......:              U_ZFATF028
Obs......:
=====================================================================================
*/
Static Function ZFATF028I(cMarca,lMarcar)
Local aAreaINV  := (cAliasSC)->( GetArea() )

dbSelectArea(cAliasSC)
(cAliasSC)->( dbGoTop() )
While !(cAliasSC)->( Eof() )
    RecLock( (cAliasSC), .F. )
    (cAliasSC)->TR_OK := IIf( lMarcar, cMarca, '  ' )
    MsUnlock()
    (cAliasSC)->( dbSkip() )
EndDo
RestArea( aAreaINV )

Return(.T.)


/*
=====================================================================================
Programa.:              ZFATF028T
Autor....:              A. Oliveira
Data.....:              03/06/2026
Descricao / Objetivo:   Função para criar as colunas do grid
Doc. Origem:            
Solicitante:            Faturamento
Uso......:              
Obs......:
=====================================================================================
*/
Static Function ZFATF028T(cCampo,cTitulo,nArrData,cPicture,nAlign,nSize,nDecimal)
Local aColumn
Local bData      := {||}
Default nAlign   := 1
Default nSize    := 20
Default nDecimal := 0
Default nArrData := 0  
        
If nArrData > 0
    bData := &("{||" + cCampo +"}")   //&("{||oBrowse:DataArray[oBrowse:At(),"+STR(nArrData)+"]}")
EndIf
    
/* Array da coluna
[n][01] Título da coluna
[n][02] Code-Block de carga dos dados
[n][03] Tipo de dados
[n][04] Máscara
[n][05] Alinhamento (0=Centralizado, 1=Esquerda ou 2=Direita)
[n][06] Tamanho
[n][07] Decimal
[n][08] Indica se permite a edição
[n][09] Code-Block de validação da coluna após a edição
[n][10] Indica se exibe imagem
[n][11] Code-Block de execução do duplo clique
[n][12] Variável a ser utilizada na edição (ReadVar)
[n][13] Code-Block de execução do clique no header
[n][14] Indica se a coluna está deletada
[n][15] Indica se a coluna será exibida nos detalhes do Browse
[n][16] Opções de carga dos dados (Ex: 1=Sim, 2=Não)
*/
aColumn := {cTitulo,bData,,cPicture,nAlign,nSize,nDecimal,.F.,{||.T.},.F.,{||.T.},NIL,{||.T.},.F.,.F.,{}}

Return {aColumn}


/*
=====================================================================================
Programa.:              ZFATF028G
Autor....:              A. Oliveira
Data.....:              20/10/2020
Descricao / Objetivo:   
Doc. Origem:            
Solicitante:            Faturamento
Uso......:              
Obs......:
=====================================================================================
*/
Static Function ZFATF028G()
Local nJanAltu := 430      
Local nJanLarg := 650
Local lOk           := .F.
Local cNota         := ""                  
Local cSerie        := ""
Local dEmis         := STOD("  /  /    ")
Local cChassi       := ""
Local cDescri       := ""
Local cPedido       := ""
Local cTPVenda      := "" 
Local y
Local i 
Local aSizeAut      := MsAdvSize(,.F.,400)
Private __cArqTxt   := "SPOOL\ZFATR004.XLSX"         //"\spool\JSON_ZWSR013_" + cValToChar(ThreadID()) + ".txt"
Private aAttach     := {}
Private aRadio      := {}
Private _aObsQ      := {}
Private aEnvMail    := {}
Private cEmail      := ""
Private lMail       := .F.
Private _aArea      := GetArea()
Private cHtml       := ""
aObjects := {}
AAdd( aObjects, { 0,    41, .T., .F. } )
AAdd( aObjects, { 100, 100, .T., .T. } )
AAdd( aObjects, { 0,    75, .T., .F. } )
aInfo := { aSizeAut[ 1 ], aSizeAut[ 2 ], aSizeAut[ 3 ], aSizeAut[ 4 ], 3, 3 }
aPosObj := MsObjSize( aInfo, aObjects )
aPosGet := MsObjGetPos(aSizeAut[3]-aSizeAut[1],305,;
                       {{10,40,95,140,200,234,268,200,225,260,285,260},;
                        {10,40,111,140,223,268,63},;
                        {5,70,160,205,295},;
                        {6,34,200,215},;
                        {6,34,80,113,160,185},;
                        {6,34,245,268,260},;
                        {10,50,150,190},;
                        {273,130,190},;
                        {8,45,80,103,139,173,200,235,270},;
                        {133,190,144,190,289,293},;
                        {142,293,140},;
                        {9,47,188,148,9,146} } )

    DEFINE MSDIALOG oDlgSCt TITLE cCadastro+" informe o email" FROM 000, 000 TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
    
    @ 036,007 SAY "E-mail" OF oDlgSCt PIXEL SIZE 050,006
    @ 033,0060 GET oEMail VAR cEMail MEMO when .T.  SIZE 240,026 PIXEL OF ODLG 

    @ 070,170  BUTTON oBtnSair PROMPT "Confirmar" SIZE 60, 014 OF oDlgSCt ACTION (lOk := .T. ,oDlgSCt:End()) PIXEL 
    @ 070,240  BUTTON oBtnSair PROMPT "Sair"      SIZE 60, 014 OF oDlgSCt ACTION (lOk := .F. ,oDlgSCt:End()) PIXEL

    ACTIVATE MSDIALOG oDlgSCt CENTERED

    TRB->( DbSetOrder(1) )
    TRB->( DbGoTop() )
    While !TRB->(Eof())

    If !Empty(TRB->TR_OK) //Se diferente de vazio, é porque foi marcado
        
        RecLock( (cAliasSC), .F. )
        (cAliasSC)->TR_OK := '  '
        MsUnlock()
        
        cNota     := TRB->TR_NOTA
        cSerie    := TRB->TR_SERIE
        cCHASSI   := TRB->TR_CHASSI
        cDescri   := TRB->TR_DESCRI
        dEmis     := TRB->TR_EMISSAO
        cPedido   := TRB->TR_PEDIDO
        cTpVenda  := TRB->TR_TPVENDA
        cNome     := TRB->TR_NOME   //Recusado por: " + _cCodUs + " - " + _cNomeUs + " Data: " + DTOC(Date()) + " Hora: " + Time()
        cNomeRed  := TRB->TR_NREDUZ
        nCNPJ     := TRB->TR_CNPJ
        //ND2RECO   := TRB->TR_RECO
        
        IF lOk  .AND. !Empty(cEmail) 
            Grv_email(cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ)
            lMail := .T.
        EndIf
    ENDIF

    TRB->( dbSkip() )

EndDo

IF lOk 
   MsgInfo("Processamento realizado com sucesso!!")
ENDIF

//Envia e-mail
If lMail

    //Chamada para gerar o relatório com os dados escolhidos = TRB
    //U_ZFATR010(_dDtIni,_dDtFim,aEnvMail)  
    ZFATR028A()   
    For i := 1 to len(aEnvMail)

        cObs    := ""
        cMail   := aEnvMail[i][1]
        //cCadastro  := aEnvMail[i][2]
        cNota   := aEnvMail[i][4] + aEnvMail[i][5]
        _DesMot := aEnvMail[i][9]
        _cRot   := aEnvMail[i][10]
        _Emis   := aEnvMail[i][6]
        _Ped    := aEnvMail[i][7]
        _TpV    := aEnvMail[i][8]
        x       := i
        y       := i
        cSC     := aEnvMail[y][11] 

        //Dispara o email
        U_ZGENMAIL(	cMail ,	, cCadastro, cHtml , aAttach , , , , _cRot, , )   //Parâmetro 05 = Anexos

    Next i
Endif

//Popular_Temporaria()
//TRB->( dbGotop() )
//oBrowse:Refresh(.T.) 
Return()


/*
=====================================================================================
Programa.:              Grv_email
Autor....:              A. Oliveira
Data.....:              03/06/2026
Descricao / Objetivo:   
Doc. Origem:                  
Solicitante:            Faturamento
Uso......:              U_ZFATF028
Obs......:
=====================================================================================
*/ 
Static Function Grv_email(cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ)

    AADD(_aObsQ,{cEMail,cCHASSI,cDescri,cNota,cSerie,dEmis,cPedido,cTpVenda,cNome,cNomeRed,nCNPJ})

    If File(__cArqTxt) //--Verifica existencia do arquivo
        AADD(aAttach, __cArqTxt)
    EndIf

    // 1. Montagem do HTML
    cHtml += "<html>"
    cHtml += "<head>"
    cHtml += "  <style>"
    cHtml += "      body { font-family: Arial, sans-serif; color: #333; }"
    cHtml += "      h2 { color: #0056b3; }"
    cHtml += "      table { border-collapse: collapse; width: 100%; }"
    cHtml += "      th, td { border: 1px solid #dddddd; text-align: left; padding: 8px; }"
    cHtml += "      th { background-color: #f2f2f2; }"
    cHtml += "  </style>"
    cHtml += "</head>"
    cHtml += "<body>"
    cHtml += "  <h2>Olá, tudo bem?</h2>"
    cHtml += "  <p>Este é um e-mail automático enviado pelo <b>Protheus - </b>" + cCadastro + ".</p>"
    cHtml += "  <p>Confira a tabela em anexo.</p>"
    cHtml += "  <br>"
    cHtml += "  <p>Atenciosamente,<br><i>Setor de TI</i></p>"   
    cHtml += "</body>"
    cHtml += "</html>"

    /*cHtml += "<html>"
    cHtml += "<head>"
    cHtml += "<meta charset='UTF-8'>"
    cHtml += "<style>"
    cHtml += "  table { border-collapse: collapse; width: 100%; font-family: Arial, sans-serif; }"
    cHtml += "  th { background-color: #4CAF50; color: white; border: 1px solid #dddddd; text-align: left; padding: 8px; }"
    cHtml += "  td { border: 1px solid #dddddd; text-align: left; padding: 8px; }"
    cHtml += "  tr:nth-child(even) { background-color: #f2f2f2; }"
    cHtml += "</style>"
    cHtml += "</head>"
    cHtml += "<body>"
    cHtml += "<h2>RelatÃ³rio de Vendas</h2>"
    cHtml += "<table>"
    cHtml += "  <tr>"
    cHtml += "    <th>CÃ³digo</th>"
    cHtml += "    <th>Produto</th>"
    cHtml += "    <th>Quantidade</th>"
    cHtml += "    <th>Valor (R$)</th>"
    cHtml += "  </tr>"
    cHtml += "  <tr>"
    cHtml += "    <td>001</td>"
    cHtml += "    <td>Produto A</td>"
    cHtml += "    <td>10</td>"
    cHtml += "    <td align='right'>150,00</td>"
    cHtml += "  </tr>"
    cHtml += "  <tr>"
    cHtml += "    <td>002</td>"
    cHtml += "    <td>Produto B</td>"
    cHtml += "    <td>5</td>"
    cHtml += "    <td align='right'>300,00</td>"
    cHtml += "  </tr>"
    cHtml += "</table>"
    cHtml += "</body>"
    cHtml += "</html>"*/

    //if _Vez = 1
    //    cEMail +=  Chr(13) + Chr(10) + "<br/> Nota: " + cNota + " - " + cSerie + " " + cDescri + Chr(13) + Chr(10)
    //else
    //    cEMail =  "<br/> Nota: " + cNota + " " + cSerie + " " + cDescri
    //Endif

    //_Vez ++

    aadd(aEnvMail,{cEMail , cCadastro , cCadastro , cHtml , cSerie , dEmis , cPedido , cTpVenda , cNome, cNomeRed , nCNPJ , Alltrim(cCHASSI)})

Return()


Static Function fQuery()
	Local cQuery := ""	

    _dDtIni := Dtos(MV_par01)
    _dDtFim := Dtos(MV_par02)

	cQuery += CRLF + " SELECT  DISTINCT "
	cQuery += CRLF + " 			SD2.D2_FILIAL AS E1_FILIAL,SD2.R_E_C_N_O_ D2REGIS, "
	cQuery += CRLF + "          COALESCE(VRK.VRK_PEDIDO, '   ')  AS VRJ_PEDIDO, "
	cQuery += CRLF + "          SD2.D2_PEDIDO ,  "
 	cQuery += CRLF + "          C5_XTIPVEN TPVENDA,  "
	cQuery += CRLF + "          SF2.F2_COND AS VRJ_FORPAG,  "
	cQuery += CRLF + "          COALESCE(VV3.VV3_DESCRI,'  ' ) AS VV3_DESCRI,  "
	cQuery += CRLF + "          SD2.D2_NUMSERI AS VRK_CHASSI,  "
	cQuery += CRLF + "          COALESCE( VV2.VV2_OPCION, ' ') AS VV2_OPCION,   "
	cQuery += CRLF + "          COALESCE( VX5.VX5_DESCRI, ' ') AS VX5_DESCRI,   "
	cQuery += CRLF + "          COALESCE(VX5B.VX5_DESCRI, ' ') AS COREXT,  "
	cQuery += CRLF + "          COALESCE(VRK.VRK_MODVEI,VV1.VV1_MODVEI,' ' ) AS VRK_MODVEI,   "
	cQuery += CRLF + "          SC6.C6_XMODVEI,   "
	cQuery += CRLF + "          COALESCE(VRK.VRK_FABMOD, VV1.VV1_FABMOD,' ') AS VRK_FABMOD,   "
	cQuery += CRLF + "          SC6.C6_XFABMOD,   "
	cQuery += CRLF + "          SF2.F2_DOC     AS VV0_NUMNFI,  "
	cQuery += CRLF + "          SF2.F2_SERIE   AS VV0_SERNFI,  "
	cQuery += CRLF + "          SF2.F2_EMISSAO AS VV0_DATEMI,   "
	cQuery += CRLF + "          COALESCE(VRK.VRK_VALTAB, SC6.C6_XPRCTAB) AS VRK_VALTAB ,  "
	cQuery += CRLF + "          SF2.F2_VALFAT,  "
	cQuery += CRLF + "          SF2.F2_CHVNFE,  "
	cQuery += CRLF + "          COALESCE(SE1.E1_EMISSAO,' ') AS E1_EMISSAO,  "
	cQuery += CRLF + "          COALESCE(SE1.E1_VENCTO ,' ') AS E1_VENCTO,  "
	cQuery += CRLF + "          COALESCE(SE1.E1_BAIXA  ,' ') AS E1_BAIXA,  "
	cQuery += CRLF + "          COALESCE(SE1.E1_VALOR  , 0 ) AS E1_VALOR,  "
	cQuery += CRLF + "          COALESCE(SE1.E1_PARCELA,' ') AS E1_PARCELA,   "
	cQuery += CRLF + "          COALESCE(SE1.E1_SALDO  ,0  ) AS E1_SALDO,  "
	cQuery += CRLF + "          SA1.A1_CGC, "
	cQuery += CRLF + "          SA1.A1_NOME, "
	cQuery += CRLF + "          SA1.A1_MUN, "
	cQuery += CRLF + "          SA1.A1_EST, "
	cQuery += CRLF + "          SE4.E4_DESCRI, "
	cQuery += CRLF + "          COALESCE( SD1.D1_NFORI,'         ') AS D1_NFORI, "
	cQuery += CRLF + "          COALESCE( SD1.D1_DOC  ,'         ') AS D1_DOC, "
	cQuery += CRLF + "          COALESCE( SD1.D1_SERIE,'   '      ) AS D1_SERIE, "
	cQuery += CRLF + "          SF2.F2_EMISSAO, "
	cQuery += CRLF + "          COALESCE(VV1.VV1_CODMAR, SC6.C6_XCODMAR) AS VV0_CODMAR,  "
	cQuery += CRLF + "          SA1.A1_NREDUZ, "
	cQuery += CRLF + "          COALESCE( SD1.D1_EMISSAO,'      ') AS D1_EMISSAO,  "
	cQuery += CRLF + "          SD2.D2_COD,	"
	cQuery += CRLF + "          COALESCE (VRL.VRL_XFORPA, '  ') AS VRL_XFORPA,  "
	cQuery += CRLF + "          COALESCE ((SELECT E4.E4_DESCRI FROM " + RetSqlName( "SE4" ) + " E4 WHERE E4.E4_FILIAL = '" + xFilial("SE4") + "' AND  E4.E4_CODIGO = VRL.VRL_XFORPA AND E4.D_E_L_E_T_ = ' ' ), ' ') AS DESCRI  "
	cQuery += CRLF + " FROM " + RetSqlName( "SD2" ) + " SD2 "
	cQuery += CRLF + "		JOIN " + RetSqlName( "SF2" ) + " SF2   "
	cQuery += CRLF + "          ON  SF2.F2_FILIAL  = '" + xFilial("SF2") + "'   "
	cQuery += CRLF + "          AND SF2.F2_DOC     = SD2.D2_DOC   "
	cQuery += CRLF + "          AND SF2.F2_SERIE   = SD2.D2_SERIE "
	cQuery += CRLF + "          AND SF2.F2_CLIENTE = SD2.D2_CLIENTE   "
	cQuery += CRLF + "          AND SF2.F2_LOJA    = SD2.D2_LOJA   "
	cQuery += CRLF + "          AND SF2.D_E_L_E_T_ = ' '  "
	cQuery += CRLF + "		JOIN " + RetSqlName( "SC6" ) + " SC6   "
	cQuery += CRLF + "  		ON  SC6.C6_FILIAL   = '" + xFilial("SC6") + "'  "
	cQuery += CRLF + "  		AND SC6.C6_NUM      = SD2.D2_PEDIDO   "
	cQuery += CRLF + "  		AND SC6.C6_ITEM     = SD2.D2_ITEMPV   "
	cQuery += CRLF + "  		AND SC6.D_E_L_E_T_  = ' '   "
	cQuery += CRLF + "		JOIN " + RetSqlName( "SC5" ) + " SC5   "
	cQuery += CRLF + "          ON  SC5.C5_FILIAL  = '" + xFilial("SC5") + "'   "
	cQuery += CRLF + "          AND SC5.C5_NUM     = SC6.C6_NUM  "
	cQuery += CRLF + "          AND SC5.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "		JOIN " + RetSqlName( "SA1" ) + " SA1   "
	cQuery += CRLF + "         	ON  SA1.A1_FILIAL = '" + xFilial("SA1") + "'   "
	cQuery += CRLF + "          AND SA1.A1_COD   = SD2.D2_CLIENTE  "
	cQuery += CRLF + "          AND SA1.A1_LOJA  = SD2.D2_LOJA   "
	cQuery += CRLF + "   	    AND SA1.D_E_L_E_T_ = ' '   "
	cQuery += CRLF + " 		JOIN " + RetSqlName( "SE4" ) + " SE4   "
	cQuery += CRLF + "         	ON  SE4.E4_FILIAL  = '" + xFilial("SE4") + "'   "
	cQuery += CRLF + "         	AND SE4.E4_CODIGO  = SF2.F2_COND   "
	cQuery += CRLF + "         	AND SE4.D_E_L_E_T_ = ' '   "
	cQuery += CRLF + "		LEFT JOIN " + RetSqlName( "VV0" ) + " VV0   "
	cQuery += CRLF + "         	ON  VV0.VV0_FILIAL = '" + xFilial("VV0") + "'   "
	cQuery += CRLF + "         	AND VV0.VV0_CODCLI = SD2.D2_CLIENTE   "
	cQuery += CRLF + "         	AND VV0.VV0_LOJA   = SD2.D2_LOJA   "
	cQuery += CRLF + "         	AND VV0.VV0_SERNFI = SD2.D2_SERIE "
	cQuery += CRLF + "         	AND VV0.VV0_NUMNFI = SD2.D2_DOC "
	cQuery += CRLF + "         	AND VV0.D_E_L_E_T_ = ' '      "
	cQuery += CRLF + "		LEFT JOIN " + RetSqlName( "VV1" ) + " VV1    "
	cQuery += CRLF + "         	ON  VV1.VV1_FILIAL = '" + xFilial("VV1") + "'  "
	cQuery += CRLF + "         	AND VV1.VV1_CHASSI = SD2.D2_NUMSERI   "
	cQuery += CRLF + "         	AND VV1.D_E_L_E_T_ = ' '  "
	cQuery += CRLF + " 		LEFT JOIN " + RetSqlName( "VV2" ) + " VV2     "
	cQuery += CRLF + "         	ON  VV2.VV2_FILIAL = '" + xFilial("VV2") + "'  "
	cQuery += CRLF + "         	AND VV2.VV2_CODMAR = VV1.VV1_CODMAR     "
	cQuery += CRLF + "         	AND VV2.VV2_MODVEI = VV1.VV1_MODVEI    "
	cQuery += CRLF + "         	AND VV2.VV2_SEGMOD = VV1.VV1_SEGMOD    "
	cQuery += CRLF + "         	AND VV2.D_E_L_E_T_ = ' '   "
	cQuery += CRLF + "   	LEFT JOIN " + RetSqlName( "VRK" ) + " VRK   "
	cQuery += CRLF + "         	ON  VRK.VRK_FILIAL = '" + xFilial("VRK") + "' "
	cQuery += CRLF + "         	AND VRK.VRK_NUMTRA = VV0.VV0_NUMTRA  "
	cQuery += CRLF + "         	AND VRK.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "   	LEFT JOIN " + RetSqlName( "VRJ" ) + " VRJ  "
	cQuery += CRLF + "         	ON  VRJ.VRJ_FILIAL = VRK.VRK_FILIAL  "
	cQuery += CRLF + "     		AND VRJ.VRJ_PEDIDO = VRK.VRK_PEDIDO  "
	cQuery += CRLF + "         	AND VRJ.D_E_L_E_T_ = ' '   "
	cQuery += CRLF + "		JOIN " + RetSqlName( "VV3" ) + " VV3   "
	cQuery += CRLF + "         	ON  VV3.VV3_FILIAL  = '" + xFilial("VV3") + "'   "
	cQuery += CRLF + "			AND VV3.D_E_L_E_T_  = ' ' "
	cQuery += CRLF + "         	AND (VV3.VV3_TIPVEN = SC5.C5_XTIPVEN OR VV3.VV3_TIPVEN = VRJ.VRJ_TIPVEN) "
	cQuery += CRLF + " 		LEFT JOIN " + RetSqlName( "SD1" ) + " SD1   "
	cQuery += CRLF + "         	ON  SD1.D1_FILIAL  = '" + xFilial("SD1") + "'   "
	cQuery += CRLF + "         	AND SD1.D1_TIPO    = 'D'   "
	cQuery += CRLF + "         	AND SD1.D1_NFORI   = SF2.F2_DOC   "
	cQuery += CRLF + "         	AND SD1.D1_SERIORI = SF2.F2_SERIE   "
	cQuery += CRLF + "         	AND SD1.D_E_L_E_T_ = ' '   "
	cQuery += CRLF + "   	LEFT JOIN " + RetSqlName( "VX5" ) + " VX5  ON  VX5.VX5_FILIAL = '" + xFilial("VX5") + "' AND  VX5.VX5_CHAVE = '068' AND  VX5.VX5_CODIGO = VV2.VV2_OPCION AND  VX5.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "   	LEFT JOIN " + RetSqlName( "VX5" ) + " VX5B ON VX5B.VX5_FILIAL = '" + xFilial("VX5") + "' AND VX5B.VX5_CHAVE = '067' AND VX5B.VX5_CODIGO = VV2.VV2_COREXT AND VX5B.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "		LEFT JOIN " + RetSqlName( "SE1" ) + " SE1   "
	cQuery += CRLF + "          ON  SE1.E1_FILIAL  = '" + xFilial("SE1") + "'   "
	cQuery += CRLF + "          AND SE1.E1_NUM     = SD2.D2_DOC   "
	cQuery += CRLF + "          AND SE1.E1_PREFIXO = SD2.D2_SERIE   "
	cQuery += CRLF + "          AND SE1.E1_CLIENTE = SD2.D2_CLIENTE   "
	cQuery += CRLF + "          AND SE1.E1_LOJA    = SD2.D2_LOJA "
	cQuery += CRLF + "		LEFT  JOIN " + RetSqlName( "VRL" ) + " VRL  "
	cQuery += CRLF + "      	ON  VRL.VRL_FILIAL = '" + xFilial("VRL") + "' "
	cQuery += CRLF + "          AND VRL.VRL_PEDIDO = VRK.VRK_PEDIDO "
	cQuery += CRLF + "          AND VRL.VRL_ITEPED = VRK.VRK_ITEPED "
	cQuery += CRLF + "          AND VRL.VRL_E1NUM  = VRK.VRK_PEDIDO "
	cQuery += CRLF + "          AND VRL.VRL_E1PARC = SE1.E1_PARCELA"
//	cQuery += CRLF + "          AND VRL.VRL_XFORMA = SE1.E1_XFORMA   "
	cQuery += CRLF + "          AND VRL.VRL_E1PREF = 'PVM' "
	cQuery += CRLF + "          AND VRL.D_E_L_E_T_ = ' '  "
	cQuery += CRLF + "	WHERE   SD2.D2_FILIAL    = '" + xFilial("SD2") + "' "
	cQuery += CRLF + " 		AND SD2.D_E_L_E_T_   = ' ' "
    cQuery += CRLF + "      AND SC5.C5_XTIPVEN   = '01'" 
    cQuery += CRLF + "      AND SUBSTR(SA1.A1_CGC,1,10) = '2940262200' "    
    cQuery += CRLF + "      AND SD2.D2_DOC       <> ' '"
    cQuery += CRLF + "      AND SD2.D2_NUMSERI   <> ' '"          
    cQuery += CRLF + "	AND SE1.E1_EMISSAO BETWEEN '" + _dDtIni + "' AND '" + _dDtFim + "' "
    cQuery += CRLF + "         AND SE1.E1_BAIXA <> ' ' "
	cQuery += CRLF + " ORDER BY 1,2, 11,12 ,25 "

Return cQuery

/*
=====================================================================================
Programa.:              ZFATR028A
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              26/02/20
Descricao / Objetivo:   Relatorio de Faturamento x Titulos Pendentes
Doc. Origem:            
Solicitante:            Comercial
Uso......:              
Obs......:
=====================================================================================
*/
Static Function ZFATR028A() 
    Local lRet          := .F.
    Local cExtens       := "Arquivo XML | *.XML"
	Local cTitulo	    := "Escolha o caminho para salvar o arquivo!"
	Local cMainPath     := "\"
	Local cArquivo	    := ""
	Private bVldDt      := {|| lRet := Empty(MV_PAR06) .And. Empty(MV_PAR08),; 
                            IIF( !lRet,; 
                            ( MV_PAR01 :=  CtoD(''),; 
                              MV_PAR02 :=  CtoD('') ),;
                            Nil ),;
                            lRet }
    
    Private bVldCli     := {|| lRet := Empty(MV_PAR06) .And. Empty(MV_PAR08),; 
                            IIF( !lRet,; 
                            ( MV_PAR03 :=  Space( TamSX3('A1_COD')[1] ) ),;
                            Nil ),;
                            lRet }

    Private bVldLoj     := {|| lRet := Empty(MV_PAR06) .And. Empty(MV_PAR08),; 
                            IIF( !lRet,; 
                            ( MV_PAR04 :=  Space( TamSX3('A1_LOJA')[1] ) ),;
                            Nil ),;
                            lRet }

    Private aRet        := {}

    cArquivo := cGetFile(cExtens,cTitulo,,cMainPath,.F.)
    If !Empty(cArquivo)
        Processa({|| zRel028A(cArquivo)},"Gerando Relatório de Titulos Liquidados..."	)
    EndIf

Return()


/*
=====================================================================================
Programa.:              zRel028A
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              26/02/2020
Descricao / Objetivo:   Gera Excel 
Doc. Origem:            
Solicitante:            Comercial
Uso......:              ZFATF028
Obs......:
=====================================================================================
*/
Static Function zRel028A(cArquivo)
	Local cQuery		:= ""
	Local cAba1			:= "Titulos Liquidados"
	Local cTabela1		:= "Relação de Titulos Liquidados"
	Local oFWMsExcel
	Local oExcel

/*
If !ApOleClient( "MSExcel" )
    MsgAlert( "Microsoft Excel n„o instalado!!" )
    Return
EndIf
*/

 	TRB->(dbGoTop())
	If TRB->(!Eof())
	
		// Criando o objeto que ir· gerar o conte?do do Excel.
		oFWMsExcel := FWMSExcelEx():New()

		// Aba 01
		oFWMsExcel:AddworkSheet(cAba1) // N„o utilizar n?mero junto com sinal de menos. Ex.: 1-.

		// Criando a Tabela.
		oFWMsExcel:AddTable( cAba1	,cTabela1	)

		// Criando Colunas.
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Num. Pedido"					,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Rede"				            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chassi"			            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Opcional"			            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descr. Opcional"	            ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Descr. Cor Externa"           ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Modelo"                       ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Ano Fabr/Mod"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Numero NF"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Serie NF"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Emissão Pedido"            ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Vlr Tabela"                   ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Vlr Faturado"                 ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Chave NF"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1 ,cTabela1   ,"Dt Emissão Nota Fiscal"       ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cond. Pagto"                  ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Desc. Cond. Pagto"            ,1	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Forma. Pagto"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Desc. Forma. Pagto"           ,1	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Emissão Tit."              ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Vencimento Tit."           ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Dt Baixa Financeira"          ,2	,4	,.F.	) // Center - Data
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Valor Tit."                   ,3	,2	,.F.	) // Right - Number
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Parcela"                      ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Saldo"                        ,3	,2	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"CPF/CNPJ"                     ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome"                         ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Municipio"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Estado"                       ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Devolução"                    ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"NF Devolucao"                 ,2	,1	,.F.	) // Center - Texto
        oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Serie NF Devolução"           ,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Data NF Devolução"            ,2	,4	,.F.	) // Center - Data
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Cód. Marca"                   ,2	,1	,.F.	) // Center - Texto
		oFWMsExcel:AddColumn( cAba1	,cTabela1	,"Nome Fantasia"                ,2	,1	,.F.	) // Center - Texto
		
		While TRB->(!EoF())

			oFWMSExcel:AddRow( cAba1	,cTabela1	,{ 	IIF( !EMPTY(TRB->VRJ_PEDIDO) , TRB->VRJ_PEDIDO , TRB->D2_PEDIDO ),;    //--Num. Pedido
													TRB->VV3_DESCRI,;    //--Rede
													TRB->VRK_CHASSI,;    //--Chassi
													TRB->VV2_OPCION,;    //--Opcional	
													TRB->VX5_DESCRI,;    //--Descr. Opcional	
													TRB->COREXT,;    //--Descr. Cor Externa
													IIF(!Empty( TRB->VRK_MODVEI ) , TRB->VRK_MODVEI , TRB->C6_XMODVEI ) ,;    //--Modelo           
													IIF(!Empty( TRB->VRK_FABMOD ) , TRB->VRK_FABMOD , TRB->C6_XFABMOD ) ,;    //--Ano Fabr/Mod
													TRB->VV0_NUMNFI,;    //--Numero NF             
													TRB->VV0_SERNFI,;    //--Serie NF                
													IIF( Empty( SToD( TRB->VV0_DATEMI ) ), "", SToD( TRB->VV0_DATEMI ) ),;    //--Dt Emiss„o Pedido
													TRB->VRK_VALTAB,;    //--Vlr Tabela
													TRB->F2_VALFAT,;    //--Vlr Faturado
													TRB->F2_CHVNFE,;    //--Chave NF
													IIF( Empty( SToD( TRB->F2_EMISSAO ) ), "", SToD( TRB->F2_EMISSAO ) ),;  //--Dt Emiss„o Nota Fiscal
													TRB->VRJ_FORPAG,;
													TRB->E4_DESCRI,;
													TRB->VRL_XFORPA,;
													TRB->DESCRI,;                                                        
													IIF( Empty( SToD( TRB->E1_EMISSAO ) ), "", SToD( TRB->E1_EMISSAO ) ),;    //--Dt Emiss„o Tit.
													IIF( Empty( SToD( TRB->E1_VENCTO  ) ), "", SToD( TRB->E1_VENCTO  ) ),;    //--Dt Vencimento Tit.
													IIF( Empty( SToD( TRB->E1_BAIXA   ) ), "", SToD( TRB->E1_BAIXA   ) ),;    //--Dt Baixa Financeira  
													TRB->E1_VALOR,;    //--Valor Tit.
													TRB->E1_PARCELA,;    //--Parcela
													TRB->E1_SALDO,;    //--Saldo
													TRB->A1_CGC,;    //--CPF/CNPJ
													TRB->A1_NOME,;    //--Nome
													TRB->A1_MUN,;   //--Municipio
													TRB->A1_EST,;   //--Estado
													IIF( !Empty( TRB->D1_NFORI ), "Sim", "Não" ),;  //--DevoluÁ„o
													TRB->D1_DOC,;   //--NF Devolucao
													TRB->D1_SERIE,;  //--Serie NF Devolucao
													IIF( Empty( SToD( TRB->D1_EMISSAO ) ), "", SToD( TRB->D1_EMISSAO ) ),;    //--Dt NF Devolucao
													TRB->VV0_CODMAR,;  //--CÛd. Marca
													TRB->A1_NREDUZ })  //--Nome Fantasia
			TRB->(DbSkip())
		END

		// Ativando o arquivo e gerando o xml.
		oFWMsExcel:Activate()
		oFWMsExcel:GetXMLFile(cArquivo)

		oFWMsExcel:DeActivate()
		FreeObj(oFWMsExcel)

		// Abrindo o excel e abrindo o arquivo xml.
		oExcel := MsExcel():New()           // Abre uma nova conex„o com Excel.
		oExcel:WorkBooks:Open(cArquivo)     // Abre uma planilha.
		oExcel:SetVisible(.T.)              // Visualiza a planilha.
		oExcel:Destroy()                    // Encerra o processo do gerenciador de tarefas.

	Else
		ApMsgAlert( "Não foi encontrado nenhuma nota fiscal com os parametros informados!!" )
	EndIf

	TRB->(DbCloseArea())

Return()
