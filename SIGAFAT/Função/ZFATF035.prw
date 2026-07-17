#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF035
    Função para o envio do arquivo .txt "Arquivo de Faturamento" (ENVIADO PELA CAOA) - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 19/12/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
        MMMM_DDMMAAAA_SSSSS
        MMMM = código da montadora no sistema Floor Plan
        DDMMAAAA = data da posição de limite
        SSSSS = número sequencial do lote
        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF035(aLote) // Recebe array com as notas selecionadas para envio do arquivo de faturamento

Local lRet      := .F.
Local cDocNf    := ""
Local cSerieNf  := ""
Local cCliente  := ""
Local cLoja     := ""
Local nPos      := 0

For nPos := 1 To Len(aLote)

    cDocNf   := AllTrim( aLote[nPos][1][2] )
    cSerieNf := AllTrim( aLote[nPos][2][2] )
    cCliente := AllTrim( aLote[nPos][3][2] )
    cLoja    := AllTrim( aLote[nPos][4][2] )

    // Busca o XML
    cXml := U_ZGENXML( cDocNf, cSerieNf ) // Funcao que consulta o XML

    // Salvar o XML no mesmo diretório do arquivo .txt
    GeraXML( cXML , cDocNf , cSerieNf )
    //lRet := .T.

Next nPos

// Gerar o arquivo .txt conforme layout definido pela SAFRA
lRet := GeraTXT( aLote )

Return lRet

/*/{Protheus.doc} GeraXML
    Gerar o arquivo .XML
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 23/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraXML( cXML , cDocNf , cSerieNf )

//Local aArea     := FWGetArea()
Local oFWriter  := Nil
Local cLocalArq := ""   // Definir o local do arquivo
Local cNomeXML  := ""   // Definir o nome completo do arquivo

If Empty(cXML)

    cXML := cDocNf + "_" + cSerieNf

Endif

cNomeXML  := cDocNf + "_" + cSerieNf + ".xml"

cLocalArq := "/floorplan/Envio/" // Definir o local do arquivo
cArq      := cLocalArq + cNomeXML

//Se o arquivo existir, irá apagar
If File(cArq)

    FErase(cArq)
    
EndIf

//Cria o objeto do arquivo
oFWriter := FWFileWriter():New(cArq, .T.)

If oFWriter:Create() // se criar o arquivo preenche com as informações da Nota

    oFWriter:Write( cXML ) // Escreve o conteúdo XML no arquivo

EndIf

oFWriter:Close() // Fecha o arquivo

//FWRestArea(aArea)

Return

/*/{Protheus.doc} GeraTXT
    Gerar o arquivo .txt conforme layout definido pela SAFRA
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 23/03/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraTXT( aLote )

//Local aArea         := FWGetArea()
Local oFWriter      := Nil
Local cLocal        := ""   // Definir o local do arquivo
Local cArquivo      := ""   // Definir o nome completo do arquivo
Local cArq          := ""   // Definir o nome completo do arquivo
Local cLote         := ""   // Lote é um sequencial diário. A cada dia deve iniciar com 00001
Local cData         := ""   // Data no formato DDMMAAAA
Local cDoc          := ""   // Número da Nota Fiscal
Local cSerie        := ""   // Série da Nota Fiscal
//Local cCliente    := AllTrim( cCliente )
//Local cLoja       := AllTrim( cLoja )
Local cHeader       := ""
Local cDetalhes     := ""
Local _cAlias 	    := GetNextAlias()
Local lOk           := .F.
Local n             := 0
Local aDetalhesLote := {}

// Dados do Arquivo - Header
Local cTpRegistro   := "1"                                                                              // Tipo de registro - Header
Local cCNPJFIDC     := AllTrim(SuperGetMV("CMV_FAT027",,"64542801000161"))                              // CNPJ_FIDC
Local cNomeFIDC     := AllTrim(SuperGetMV("CMV_FAT028",,"CAOA FUNDO DE INVESTIMENTO EM DIREITO CR"))    // FIDC
Local cCNPJMontad   := AllTrim(SuperGetMV("CMV_FAT023",,"03471344000177"))                              // CNPJ_MONTADORA
Local cMontad       := AllTrim(SuperGetMV("CMV_FAT024",,"CAOA MONTADORA DE VEICULOS LTDA"))             // MONTADORA
Local cModOper      := "1"                                                                              // MOD_OPERACAO | Pode considerar como “1”

// Dados do Arquivo - Detalhes
Local cNumSeq       := ""

Private cCodEmpFP   := AllTrim(SuperGetMV("CMV_FAT025",,"22557"))   // Definir o código da montadora no sistema Floor Plan

cData := StrTran( Transform( Date(), "DD/MM/YYYY" ), "/", "" )
cLote := GeraLote() //Busca o numero do lote (sequencial diário)

cLocal   := "/floorplan/Envio/" // Definir o local do arquivo
cArquivo := cCodEmpFP + "_" + cData + "_" + cLote + ".txt"   // MMMM_DDMMAAAA_SSSSS
cArq     := cLocal + cArquivo

//Se o arquivo existir, irá apagar para recriar
If File(cArq)

    FErase(cArq)

EndIf

//Cria o arquivo
oFWriter := FWFileWriter():New(cArq, .T.)

If oFWriter:Create() // se criar o arquivo preenche com as informações da Nota

    aDetalhesLote := aClone(aLote) // Clona o array de notas para manipulação

    cQtdItens := PadL( cValToChar( Len(aDetalhesLote) ) , 5 , "0" ) // QTD_BENS | Quantidade de bens no lote | Verificar a quantidade de itens por nota (5 caracteres)
    //cVlrTot   := PadL( StrTran( cValToChar( Sum( aDetalhesLote , "VALBRUT" ) ) , "." , "") , 12 , "0" ) // VALOR_TOTAL | Somatório das NF do Lote (12 caracteres)

    //Monta Header
    cTpRegistro := Substr( cTpRegistro , 1 , 1 )                                            // TIPO_REGISTRO (1 caracter)
    cCNPJFIDC   := Substr( cCNPJFIDC , 1 , 14 )                                             // CNPJ_FIDC (14 caracteres)
    cNomeFIDC   := PadR( Substr( cNomeFIDC , 1 , 40 ) , 40 )                                // FIDC (40 caracteres)
    cCNPJMontad := Substr( cCNPJMontad , 1 , 14 )                                           // CNPJ_MONTADORA (14 caracteres)
    cMontad     := PadR( Substr( cMontad , 1 , 40 ) , 40 )                                  // MONTADORA (40 caracteres)
    cModOper    := Substr( cModOper , 1 , 1 )                                               // MOD_OPERACAO | Pode considerar como “1” (1 caracter)
    cQtdItens   := cQtdItens                                                                // QTD_BENS | Quantidade de bens no lote | Verificar a quantidade de itens por nota (5 caracteres)
    cVlrTot     := PadL( StrTran( cValToChar( (_cAlias)->VALBRUT ) , "." , "") , 12 , "0" ) // VALOR_TOTAL | Somatório das NF do Lote (12 caracteres)

    cHeader := cTpRegistro + cCNPJFIDC + cNomeFIDC + cCNPJMontad + cMontad + cModOper + cData + cQtdItens + cVlrTot + cLote

    // Insere Header no arquivo
    oFWriter:Write( cHeader + CRLF )

    For n := 1 To Len(aDetalhesLote)

        cDoc        := AllTrim( aDetalhesLote[n][1][2] )
        cSerie      := AllTrim( aDetalhesLote[n][2][2] )
        cCliente    := AllTrim( aDetalhesLote[n][3][2] )
        cLoja       := AllTrim( aDetalhesLote[n][4][2] )

        // Busca informações da Notas Fiscais
        BeginSql Alias _cAlias  
            SELECT 
                SF2.F2_FILIAL   AS FILIAL,
                SF2.F2_DOC      AS DOC,
                SF2.F2_SERIE    AS SERIE,
                SF2.F2_CHVNFE   AS CHVNFE,   
                SF2.F2_CLIENTE  AS CLIENTE,
                SF2.F2_LOJA     AS LOJA,
                SA1.A1_CGC      AS CGC,
                SA1.A1_NOME     AS NOMECLI,
                SF2.F2_EMISSAO  AS EMISSAO,
                SF2.F2_VALBRUT  AS VALBRUT,
                SD2.D2_ITEM     AS ITEM,
                SD2.D2_COD      AS COD,
                SB1.B1_DESC     AS DESCRICAO,
                SD2.D2_NUMSERI  AS CHASSI,
                //VV1.VV1_CODMAR  AS MARCA,
                VE1.VE1_DESMAR  AS DESMARCA,
                VV1.VV1_FABMOD  AS ANOMODELO
                //SD2.D2_QUANT,
                //SD2.D2_TOTAL
            FROM %Table:SF2% SF2
            LEFT JOIN %Table:SD2% SD2
                ON SD2.D2_FILIAL = SF2.F2_FILIAL
                AND SD2.D2_DOC = SF2.F2_DOC
                AND SD2.D2_SERIE = SF2.F2_SERIE
                AND SD2.D2_CLIENTE = SF2.F2_CLIENTE
                AND SD2.D2_LOJA = SF2.F2_LOJA
                AND SD2.%notDel%
            LEFT JOIN %Table:SB1% SB1
                ON SB1.B1_FILIAL = %xFilial:SB1%
                AND SB1.B1_COD = SD2.D2_COD
                AND SB1.%notDel%
            LEFT JOIN %Table:SA1% SA1
                ON SA1.A1_FILIAL = %xFilial:SA1%
                AND SA1.A1_COD = SF2.F2_CLIENTE
                AND SA1.A1_LOJA = SF2.F2_LOJA
                AND SA1.%notDel%
            LEFT JOIN %Table:VV1% VV1
                ON VV1.VV1_FILIAL = %xFilial:VV1%
                AND VV1.VV1_CHASSI = SD2.D2_NUMSERI
                AND VV1.%notDel%
            LEFT JOIN %Table:VE1% VE1
                ON VE1.VE1_FILIAL = %xFilial:VE1%
                AND VE1.VE1_CODMAR = VV1.VV1_CODMAR
                AND VE1.%notDel%
            WHERE SF2.F2_FILIAL = %xFilial:SF2%
                AND SD2.D2_DOC      = %Exp:cDoc%
                AND SD2.D2_SERIE    = %Exp:cSerie%
                AND SD2.D2_CLIENTE  = %Exp:cCliente%
                AND SD2.D2_LOJA     = %Exp:cLoja%
                AND SF2.%notDel%
        EndSQL

        If (_cAlias)->(Eof())

            return

        Endif

        // Monta Detalhes
        cCnpjDealer := Substr( AllTrim( (_cAlias)->CGC ) , 1 , 14 )                             //CNPJ_DEALER (CONCESSIONARIA) | 14 Caracteres
        cNomeDealer := PadR( Substr( AllTrim( (_cAlias)->NOMECLI ) , 1 , 40 ) , 40 )            //DEALER (NOME CONCESSIONARIA) | 40 caracteres
        cTpProduto  := "1"                                                                      //TIPO_PRODUTO | verificar como identificar o tipo do produto | 1 Caracter
        cNumNF      := PadL( AllTrim( (_cAlias)->DOC ) , 10 , "0" )                             //NUM_NF | 10 caracteres
        cChaveNF    := (_cAlias)->CHVNFE                                                        //CHAVE_NF | 44 caracteres
        cDtEmissao  := StrTran( DtoC( STOD( (_cAlias)->EMISSAO ) ), "/", "" )                   //DT_EMISSAO_NF | 8 caracteres no formato DDMMAAAA
        cNumInt     := PadL( AllTrim( (_cAlias)->DOC ) , 10 , "0" )                             //NUM_INTERNO // Pode ser o número da NF | 10 caracteres
        cTpBem      := "1"                                                                      //TIPO_BEM | verificar como identificar o tipo do produto | 1 Caracter
        cMarca      := PadR( Substr( AllTrim( (_cAlias)->DESMARCA ) , 1 , 15 ) , 15 )           //MARCA | 15 caracteres
        cModelo     := PadR( Substr( AllTrim( (_cAlias)->DESCRICAO ) , 1 , 60 ) , 60 )          //MODELO | 60 caracteres
        cChassi     := PadR( Substr( AllTrim( (_cAlias)->CHASSI ) , 1 , 20 ) , 20 )             //CHASSI | 20 caracteres
        cPlaca      := "       "                                                                //PLACA | 7 caracteres (considerando que pode não ter placa)
        cAnoFab     := Substr( AllTrim( (_cAlias)->ANOMODELO ) , 1 , 4 )                        //ANO_FAB | 4 caracteres
        cAnoMod     := Substr( AllTrim( (_cAlias)->ANOMODELO ) , 5 , 8 )                        //ANO_MODELO | 4 caracteres
        cVlrUnit    := PadL( StrTran( cValToChar( (_cAlias)->VALBRUT ) , "." , "") , 12 , "0" ) //VALOR // valor da NF | 12 caracteres
        cNumSeq     := PadL( cValToChar( n ) , 5 , "0" )                                        //NUM_SEQUENCIAL | Número sequencial de identificação de NF dentro do lote. Como vamos mandar uma NF por lote, sempre será 00001 | 5 caracteres

        cDetalhes := cCnpjDealer + cNomeDealer + cTpProduto + cNumNF + cChaveNF + cDtEmissao + cNumInt + cTpBem + cMarca + cModelo + cChassi + cPlaca + cAnoFab + cAnoMod + cVlrUnit + cNumSeq

        // Insere Detalhes no arquivo
        oFWriter:Write( cDetalhes + CRLF )

    Next

EndIf

oFWriter:Close() // Fecha o arquivo

//Se o arquivo existir, marca OK
If File(cArq)

    lOk := .T.

EndIf

If lOk // Se OK na geração do arquivo

    If RecLock( "ZB2", .T. ) //Logs de integração - ZB2

        ZB2->ZB2_FILIAL := FWXFilial("ZB2")
        ZB2->ZB2_MONTAD := cCodEmpFP
        ZB2->ZB2_ARQUIV := cArquivo
        ZB2->ZB2_LOTE   := cLote
        ZB2->ZB2_FONTE  := "ZFATF035"
        ZB2->ZB2_DATA   := Date()
        ZB2->ZB2_HORA   := Time()
        ZB2->ZB2_STATUS := "Enviado"
        ZB2->ZB2_OBS    := "Arquivo enviado para SAFRA"
        ZB2->ZB2_TIPO   := cTpRegistro
        //registrar usuário que realizou o envio do arquivo
        ZB2->ZB2_USER  := FWUser()

        ZB2->(MsUnLock())

    EndIf

    If RecLock( "ZB1", .T. ) // Logs de NF

        ZB1->ZB1_FILIAL := FWXFilial("ZB1")
        ZB1->ZB1_GRPMON := Substr( AllTrim( (_cAlias)->CGC ) , 1 , 8 )
        ZB1->ZB1_MONTAD := cCodEmpFP
        ZB1->ZB1_TIPO   := cTpRegistro 
        ZB1->ZB1_LOTE   := cLote
        ZB1->ZB1_DTLOTE := Date() 
        ZB1->ZB1_DOC    := cDoc
        ZB1->ZB1_SERIE  := cSerie
        ZB1->ZB1_CLIENT := cCliente
        ZB1->ZB1_LOJA   := cLoja
        ZB1->ZB1_EMISSA := sToD((_cAlias)->EMISSAO)
        ZB1->ZB1_CHVNFE := cChaveNF
        ZB1->ZB1_CHASSI := cChassi
        ZB1->ZB1_STATUS := "3" 
        ZB1->ZB1_MOTIVO := "" 
        ZB1->ZB1_ARQUIV := cArquivo 

        ZB1->(MsUnLock())

    EndIf

Else // SE TIVER ERRO NA GERACAO DO ARQUIVO

    If RecLock( "ZB2", .T. )

        ZB2->ZB2_FILIAL := FWXFilial("ZB2")
        ZB2->ZB2_MONTAD := cCodEmpFP
        ZB2->ZB2_ARQUIV := cArquivo
        ZB2->ZB2_LOTE   := cLote
        ZB2->ZB2_FONTE  := "ZFATF035"
        ZB2->ZB2_DATA   := Date()
        ZB2->ZB2_HORA   := Time()
        ZB2->ZB2_STATUS := "Erro"
        ZB2->ZB2_OBS    := "Erro ao criar o arquivo para envio. Verificar o processo."
        ZB2->ZB2_TIPO   := cTpRegistro
        //registrar usuário que realizou o envio do arquivo
        ZB2->ZB2_USER  := FWUser()

        ZB2->(MsUnLock())

    EndIf

EndIf

//FWRestArea(aArea)

Return lOk

/*/{Protheus.doc} GeraLote
    Gera o número do lote, que é um sequencial diário
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 06/04/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function GeraLote()

Local cAliasZB1	    := GetNextAlias()
Local dDataAtual    := Date()
Local cLote         := ""

BeginSql Alias cAliasZB1 // ALTERAR PARA ZB1
	SELECT 
		MAX(ZB1.ZB1_LOTE)    AS  LOTEZB1
	FROM %Table:ZB1% ZB1
	WHERE ZB1.%notDel%
		AND ZB1.ZB1_FILIAL 	= %xFilial:ZB1%
        AND ZB1.ZB1_DTLOTE 	= %Exp:dDataAtual%
EndSQL

If Empty(LOTEZB1)

    cLote := "00001"

Else

    cLote := PadL( cValToChar( Val(LOTEZB1) + 1 ) , 5 , "0" )

EndIf

Return cLote

/*

Exemplo de linha do arquivo de faturamento a ser enviado pela CAOA para a SAFRA:

164542801000161CAOA FUNDO DE INVESTIMENTO EM DIREITO CR03471344000177CAOA MONTADORA DE VEÍCULOS LTDA         117032026000010000117110400000106723468000190GUIMA VEICULOS LTDA                     10006888825522603034713440001775500500068888214649514251603202600068888251CHERY          T17W5L4FPC708TRYGRB                                         95PBFK31DVB092961          2026202700001070693300001

\/ CRIAR TABELA/LISTA DE NOTAS FISCAIS ENVIADAS NO LOTE \/

<table>
  <thead>
    <tr>
      <th>Nome</th>
      <th>Idade</th>
      <th>Profissão</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td>Ana</td>
      <td>28</td>
      <td>Engenheira</td>
    </tr>
    <tr>
      <td>Bruno</td>
      <td>34</td>
      <td>Designer</td>
    </tr>
  </tbody>
  <tfoot>
    <tr>
      <td colspan="3">Total de registros: 2</td>
    </tr>
  </tfoot>
</table>

*/
